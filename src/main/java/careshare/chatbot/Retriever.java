package careshare.chatbot;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * 질문에 맞는 안내 조각을 찾는다.
 *
 *   keyword   : 질문에 키워드가 들어 있는지 센다 (규칙 기반)
 *   embedding : 질문과 안내를 의미 벡터로 바꿔 가까운 것을 찾는다
 *   hybrid    : 의미 유사도에 키워드 점수를 조금 더한다
 *
 * 점수 계산(scoreAll)과 판단(decide)을 나눠 두었다. 평가 도구가 점수를 한 번만 계산하고
 * 기준값을 여러 가지로 바꿔 가며 판단만 다시 해 볼 수 있다.
 */
public class Retriever {

	/** 조각 하나의 점수 */
	public static class Scored {
		public GuideChunk chunk;
		public int kw;             // 키워드 점수
		public double sim = -1;    // 의미 유사도 (임베딩을 못 썼으면 -1)
		public boolean roleMatch;  // 이 안내가 질문한 사람의 계정 유형을 이름으로 꼽고 있나 (roles 에 USER 등이 적혀 있음)
	}

	/** 판단에 쓰는 기준값 */
	public static class Params {
		public String mode = "keyword";
		public int minKw = 2;            // keyword: 이 점수 이상이어야 찾은 것
		public double minSim = 0.5;      // embedding: 이 유사도 이상이어야 찾은 것
		public double kwWeight = 0.15;   // hybrid: 키워드 점수를 얼마나 반영하나
		public int kwCap = 8;            // hybrid: 키워드 점수는 이 값까지만 인정
		public double minFused = 0.5;    // hybrid: 합친 점수가 이 이상이어야 찾은 것
		public double roleBonus = 0.0;   // 질문한 사람의 계정 유형을 이름으로 꼽는 안내에 더하는 가산점 (고르는 데만 쓰고, 찾았는지 판단에는 쓰지 않는다)

		public static Params from(ChatbotConfig cfg) {
			Params p = new Params();
			p.mode      = cfg.str("search.mode", "keyword");
			p.minKw     = cfg.num("search.min_score", 2);
			p.minSim    = cfg.dbl("embed.min_sim", 0.5);
			p.kwWeight  = cfg.dbl("hybrid.kw_weight", 0.15);
			p.kwCap     = cfg.num("hybrid.kw_cap", 8);
			p.minFused  = cfg.dbl("hybrid.min_fused", 0.5);
			p.roleBonus = cfg.dbl("search.role_bonus", 0.0);
			return p;
		}
	}

	private ChatbotConfig cfg;
	private GuideStore store;
	private EmbeddingIndex index;

	public Retriever(ChatbotConfig cfg, GuideStore store, OllamaClient ollama) {
		this.cfg = cfg;
		this.store = store;
		this.index = new EmbeddingIndex(ollama, store, cfg.str("embed.doc", "answer"), cfg.str("embed.use", "both"));
	}

	/** 이 회원이 볼 수 있는 모든 조각의 점수. withSim 이 false 면 임베딩은 계산하지 않는다 */
	public List<Scored> scoreAll(String question, String role, boolean withSim) throws Exception {
		Map<GuideChunk, Double> sims = withSim ? index.similarities(question) : null;
		List<Scored> out = new ArrayList<Scored>();
		for (GuideChunk c : store.all()) {
			if (role != null && !c.matchesRole(role)) continue;     // 로그인 전(role == null)에는 모두 보여 준다
			Scored s = new Scored();
			s.chunk = c;
			s.kw = store.keywordScore(question, c);
			s.roleMatch = role != null && c.roles.contains(role);
			if (sims != null) { Double d = sims.get(c); if (d != null) s.sim = d; }
			out.add(s);
		}
		return out;
	}

	/**
	 * 기준값에 따라 가장 맞는 조각을 고른다. 없으면 null.
	 *   고르는 값  = 점수 + (계정이 맞는 안내면 roleBonus)
	 *   찾았는지는 가산점을 뺀 점수로 판단한다 (계정이 맞는다고 억지로 안내하지 않는다)
	 */
	public static GuideStore.Hit decide(List<Scored> all, Params p) {
		Scored best = null;
		double bestVal = -1e9, bestScore = -1e9;
		for (Scored s : all) {
			double score;
			if ("embedding".equals(p.mode))      score = s.sim;
			else if ("hybrid".equals(p.mode))    score = s.sim + p.kwWeight * Math.min(s.kw, p.kwCap) / (double) p.kwCap;
			else                                 score = s.kw;
			double v = score + (s.roleMatch ? p.roleBonus : 0);
			if (v > bestVal) { bestVal = v; bestScore = score; best = s; }
		}
		if (best == null) return null;

		boolean ok;
		if ("embedding".equals(p.mode))      ok = bestScore >= p.minSim;
		else if ("hybrid".equals(p.mode))    ok = bestScore >= p.minFused;
		else                                 ok = bestScore >= p.minKw;
		if (!ok) return null;

		GuideStore.Hit h = new GuideStore.Hit();
		h.chunk = best.chunk;
		h.score = best.kw;
		h.sim = best.sim;
		h.fused = bestScore;
		return h;
	}

	/** 설정(search.mode 등)대로 찾는다. 의미 검색이 실패하면 키워드 방식으로 대신한다 */
	public GuideStore.Hit search(String question, String role) {
		Params p = Params.from(cfg);
		boolean useEmb = !"keyword".equals(p.mode);
		try {
			return decide(scoreAll(question, role, useEmb), p);
		} catch (Exception e) {
			System.out.println("[chatbot] 의미 검색 실패 — 키워드 방식으로 대신합니다 : " + e.getMessage());
			p.mode = "keyword";
			try { return decide(scoreAll(question, role, false), p); }
			catch (Exception e2) { return null; }
		}
	}
}
