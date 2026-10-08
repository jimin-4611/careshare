import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

import careshare.chatbot.ChatbotConfig;
import careshare.chatbot.GuideStore;
import careshare.chatbot.OllamaClient;
import careshare.chatbot.Retriever;

/**
 * 챗봇 검색 평가 — 질문 목록을 돌려 "맞는 안내를 찾았는지"를 센다 (모델이 답을 쓰는 단계는 보지 않는다).
 *
 * 실행 (저장소 맨 위 폴더에서) :
 *   test/chatbot/README.txt 참고
 *
 * 쓰는 법
 *   java ... ChatbotEval compare test/chatbot/eval_dev.txt         키워드 / 의미 / 혼합을 한 표로 비교
 *   java ... ChatbotEval tune    test/chatbot/eval_dev.txt         기준값을 바꿔 가며 가장 좋은 값을 찾는다 (개발용 질문으로만)
 *   java ... ChatbotEval run     test/chatbot/eval_test.txt mode=hybrid minfused=0.55 kwweight=0.15
 *                                                                  정한 기준값으로 최종 시험 (한 번만)
 *   뒤에 detail 을 붙이면 틀린 질문을 모두 보여 준다.
 */
public class ChatbotEval {

	static class Q {
		String text, role, expected;      // expected == null 이면 안내서에 없는 질문
	}

	static class Row {
		Q q;
		List<Retriever.Scored> scores;
		long ms;
	}

	public static void main(String[] a) throws Exception {
		if (a.length < 2) { System.out.println("사용법: ChatbotEval compare|tune|run <질문파일> [옵션]"); return; }
		String cmd = a[0];
		File base = new File("src/main/webapp/WEB-INF/chatbot");
		ChatbotConfig cfg = new ChatbotConfig(new File(base, "chatbot.properties"));
		GuideStore store = new GuideStore(new File(base, "guide"));
		boolean detail = false;
		for (int i = 2; i < a.length; i++) {            // doc=answer|answer_kw|title : 안내를 벡터로 만들 때 쓰는 글
			if (a[i].toLowerCase(Locale.ROOT).startsWith("doc=")) cfg.set("embed.doc", a[i].substring(4));
			if (a[i].toLowerCase(Locale.ROOT).startsWith("use=")) cfg.set("embed.use", a[i].substring(4));
		}
		OllamaClient ollama = new OllamaClient(cfg);
		Retriever rt = new Retriever(cfg, store, ollama);
		Retriever.Params p = Retriever.Params.from(cfg);
		for (int i = 2; i < a.length; i++) {
			String s = a[i].toLowerCase(Locale.ROOT);
			if (s.equals("detail")) detail = true;
			else if (s.startsWith("mode="))      p.mode = s.substring(5);
			else if (s.startsWith("minsim="))    p.minSim = Double.parseDouble(s.substring(7));
			else if (s.startsWith("minfused="))  p.minFused = Double.parseDouble(s.substring(9));
			else if (s.startsWith("kwweight="))  p.kwWeight = Double.parseDouble(s.substring(9));
			else if (s.startsWith("minkw="))     p.minKw = Integer.parseInt(s.substring(6));
			else if (s.startsWith("rolebonus=")) p.roleBonus = Double.parseDouble(s.substring(10));
		}

		List<Q> qs = load(new File(a[1]));
		System.out.println("질문 " + qs.size() + "개  (안내가 있는 질문 " + count(qs, true) + " / 없는 질문 " + count(qs, false)
				+ ")  안내서 " + store.all().size() + "조각  임베딩 문서=" + cfg.str("embed.doc", "answer"));

		/* 점수는 질문마다 한 번만 계산한다 (의미 점수는 질문 하나에 약 2초) */
		List<Row> rows = new ArrayList<Row>();
		long t0 = System.currentTimeMillis();
		for (Q q : qs) {
			Row r = new Row();
			r.q = q;
			long t = System.currentTimeMillis();
			r.scores = rt.scoreAll(q.text, q.role, true);
			r.ms = System.currentTimeMillis() - t;
			rows.add(r);
			System.out.print(".");
		}
		System.out.println("\n점수 계산 " + (System.currentTimeMillis() - t0) / 1000 + "초 (질문당 평균 " + (System.currentTimeMillis() - t0) / qs.size() + "ms)\n");

		if (cmd.equals("recall")) recall(rows, p);
		else if (cmd.equals("compare")) compare(rows, p, detail);
		else if (cmd.equals("tune")) tune(rows, p);
		else run(rows, p, detail);
	}

	/* ── 평가 결과 하나 ── */
	static class Result {
		int posTotal, posRight, posWrongChunk, posMissed;   // 안내가 있는 질문: 맞음 / 엉뚱한 안내 / 못 찾음
		int negTotal, negRight;                              // 안내가 없는 질문: 못 찾았다고 답함
		List<String> bad = new ArrayList<String>();
		double accuracy() { return (posRight + negRight) / (double) (posTotal + negTotal); }
	}

	static Result eval(List<Row> rows, Retriever.Params p) {
		Result res = new Result();
		for (Row r : rows) {
			var hit = Retriever.decide(r.scores, p);
			String got = hit == null ? null : hit.chunk.title;
			if (r.q.expected == null) {
				res.negTotal++;
				if (got == null) res.negRight++;
				else res.bad.add("X(없어야 함) " + r.q.text + " [" + r.q.role + "]  → " + got + fmt(hit));
			} else {
				res.posTotal++;
				if (r.q.expected.equals(got)) res.posRight++;
				else if (got == null) { res.posMissed++; res.bad.add("X(못 찾음)   " + r.q.text + " [" + r.q.role + "]  정답=" + r.q.expected); }
				else { res.posWrongChunk++; res.bad.add("X(엉뚱한 안내) " + r.q.text + " [" + r.q.role + "]  정답=" + r.q.expected + "  → " + got + fmt(hit)); }
			}
		}
		return res;
	}

	static String fmt(careshare.chatbot.GuideStore.Hit h) {
		return "  (kw=" + h.score + (h.sim >= 0 ? String.format(" sim=%.3f", h.sim) : "") + ")";
	}

	static void line(String name, Result r) {
		System.out.printf("%-34s 전체 %5.1f%%  | 안내 있음 %2d/%2d (엉뚱 %d, 못 찾음 %d)  | 안내 없음 %2d/%2d%n", name, r.accuracy() * 100,
				r.posRight, r.posTotal, r.posWrongChunk, r.posMissed, r.negRight, r.negTotal);
	}

	static void compare(List<Row> rows, Retriever.Params base, boolean detail) {
		System.out.println("[비교] 키워드 / 의미 / 혼합 (기준값은 설정 파일 그대로)\n");
		Retriever.Params k = copy(base); k.mode = "keyword";
		Retriever.Params e = copy(base); e.mode = "embedding";
		Retriever.Params h = copy(base); h.mode = "hybrid";
		Result rk = eval(rows, k), re = eval(rows, e), rh = eval(rows, h);
		line("키워드 (minkw=" + k.minKw + ")", rk);
		line(String.format("의미 (minsim=%.2f)", e.minSim), re);
		line(String.format("혼합 (minfused=%.2f w=%.2f)", h.minFused, h.kwWeight), rh);
		if (detail) { show("키워드", rk); show("의미", re); show("혼합", rh); }
	}

	/** 정답 안내가 의미 점수 상위 k개 안에 있는 비율 (안내 있는 질문만, 기준값과 상관없이 순위만 본다) */
	static void recall(List<Row> rows, Retriever.Params p) {
		System.out.println("[후보 안에 정답이 있는 비율] 의미 점수 순위 기준 (후보를 모델이 다시 고르게 하면 최대 이만큼 맞힐 수 있다)\n");
		int[] ks = {1, 2, 3, 5};
		int[] hit = new int[ks.length];
		int total = 0;
		for (Row r : rows) {
			if (r.q.expected == null) continue;
			total++;
			List<Retriever.Scored> sorted = new ArrayList<Retriever.Scored>(r.scores);
			sorted.sort((x, y) -> Double.compare(y.sim + (y.roleMatch ? p.roleBonus : 0), x.sim + (x.roleMatch ? p.roleBonus : 0)));
			int rank = -1;
			for (int i = 0; i < sorted.size(); i++) if (sorted.get(i).chunk.title.equals(r.q.expected)) { rank = i + 1; break; }
			for (int j = 0; j < ks.length; j++) if (rank > 0 && rank <= ks[j]) hit[j]++;
		}
		for (int j = 0; j < ks.length; j++) System.out.printf("   상위 %d개 안에 정답 %2d/%d  (%.1f%%)%n", ks[j], hit[j], total, hit[j] * 100.0 / total);
	}

	/** 기준값을 바꿔 가며 가장 좋은 조합을 찾는다. 개발용 질문으로만 쓸 것 */
	static void tune(List<Row> rows, Retriever.Params base) {
		System.out.println("[기준값 찾기] 개발용 질문으로만 쓸 것. 점수가 같으면 '안내 없는 질문을 더 잘 걸러내는' 쪽을 고른다.\n");

		Retriever.Params bestE = null; Result bestER = null;
		for (double rb : new double[]{0, 0.02, 0.04, 0.06, 0.08, 0.10, 0.15})
			for (double s = 0.30; s <= 0.80; s += 0.01) {
				Retriever.Params p = copy(base); p.mode = "embedding"; p.minSim = s; p.roleBonus = rb;
				Result r = eval(rows, p);
				if (better(r, bestER)) { bestER = r; bestE = p; }
			}
		line(String.format("의미: minsim=%.2f rolebonus=%.2f", bestE.minSim, bestE.roleBonus), bestER);

		Retriever.Params noRole = copy(bestE); noRole.roleBonus = 0;
		Result bestNoRole = null; Retriever.Params bnp = null;
		for (double s = 0.30; s <= 0.80; s += 0.01) {
			Retriever.Params p = copy(base); p.mode = "embedding"; p.minSim = s; p.roleBonus = 0;
			Result r = eval(rows, p);
			if (better(r, bestNoRole)) { bestNoRole = r; bnp = p; }
		}
		line(String.format("  (참고) 가산점 없이: minsim=%.2f", bnp.minSim), bestNoRole);

		Retriever.Params bestH = null; Result bestHR = null;
		for (double w : new double[]{0.05, 0.10, 0.20})
			for (double rb : new double[]{0, 0.04, 0.08})
				for (double f = 0.30; f <= 1.00; f += 0.01) {
					Retriever.Params p = copy(base); p.mode = "hybrid"; p.kwWeight = w; p.minFused = f; p.roleBonus = rb;
					Result r = eval(rows, p);
					if (better(r, bestHR)) { bestHR = r; bestH = p; }
				}
		line(String.format("혼합: w=%.2f minfused=%.2f rolebonus=%.2f", bestH.kwWeight, bestH.minFused, bestH.roleBonus), bestHR);

		Retriever.Params k = copy(base); k.mode = "keyword";
		line("키워드: minkw=" + k.minKw, eval(rows, k));

		System.out.println("\n※ 위 값은 개발용 질문에 맞춰 고른 것이라 이 점수를 정확도로 쓰면 안 된다. 최종 시험(run)에서 eval_test.txt 로 한 번만 재서 보고한다.");
		System.out.println("   적용: chatbot.properties 의 search.mode / embed.min_sim / search.role_bonus / hybrid.kw_weight / hybrid.min_fused");
	}

	static boolean better(Result r, Result best) {
		if (best == null) return true;
		if (r.accuracy() != best.accuracy()) return r.accuracy() > best.accuracy();
		if (r.negRight != best.negRight) return r.negRight > best.negRight;     // 같으면 모르는 질문을 더 잘 거르는 쪽
		return false;                                                             // 그래도 같으면 처음 찾은(더 느슨한/단순한) 값을 유지
	}

	static void run(List<Row> rows, Retriever.Params p, boolean detail) {
		System.out.println("[최종 시험] mode=" + p.mode + " minkw=" + p.minKw + " minsim=" + p.minSim + " kwweight=" + p.kwWeight + " minfused=" + p.minFused + "\n");
		Result r = eval(rows, p);
		line("결과", r);
		if (detail || !r.bad.isEmpty()) show("틀린 질문", r);
	}

	static void show(String title, Result r) {
		System.out.println("\n-- " + title + " 틀린 질문 " + r.bad.size() + "개");
		for (String s : r.bad) System.out.println("   " + s);
	}

	static Retriever.Params copy(Retriever.Params b) {
		Retriever.Params p = new Retriever.Params();
		p.mode = b.mode; p.minKw = b.minKw; p.minSim = b.minSim; p.kwWeight = b.kwWeight; p.kwCap = b.kwCap; p.minFused = b.minFused; p.roleBonus = b.roleBonus;
		return p;
	}

	static int count(List<Q> qs, boolean has) {
		int n = 0;
		for (Q q : qs) if ((q.expected != null) == has) n++;
		return n;
	}

	static List<Q> load(File f) throws Exception {
		List<Q> out = new ArrayList<Q>();
		for (String line : Files.readAllLines(f.toPath(), StandardCharsets.UTF_8)) {
			String s = line.trim();
			if (s.isEmpty() || s.startsWith("#")) continue;
			String[] t = s.split("\\|");
			if (t.length != 3) { System.out.println("읽지 못한 줄: " + line); continue; }
			Q q = new Q();
			q.text = t[0].trim();
			q.role = t[1].trim().equals("-") ? null : t[1].trim();
			q.expected = t[2].trim().equals("NONE") ? null : t[2].trim();
			out.add(q);
		}
		return out;
	}
}
