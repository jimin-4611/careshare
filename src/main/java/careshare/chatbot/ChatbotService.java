package careshare.chatbot;

import java.util.ArrayList;
import java.util.List;

/**
 * 질문 하나에 답을 만든다. 서블릿과 시험 프로그램이 함께 쓴다.
 *
 *   ① 안내서에서 맞는 조각을 찾는다 (Retriever : 키워드 / 의미 검색 / 혼합) → 없으면 모델을 부르지 않고 "모르겠습니다"
 *   ② 가장 맞는 조각 하나의 문장 중 질문에 필요한 문장 번호를 모델이 고른다 (answer.mode=extract, 기본)
 *      화면에는 안내서의 문장 그대로 나가므로 오타·지어내기·엉뚱한 거절이 생길 수 없다.
 *      (answer.mode=generate 이면 모델이 문장을 새로 쓰고 AnswerGuard 가 검사한다)
 *   ④ 어디를 누르는지(steps)는 모델이 아니라 안내서에서 그대로 가져온다
 */
public class ChatbotService {

	public static class Result {
		public String answer;
		public GuideChunk chunk;    // 맞는 안내 (없으면 null)
		public int score;
		public String source;       // none(맞는 안내 없음) / extract(모델이 고른 문장) / model(모델이 쓴 답) / guide(안내서 설명 전체)
		public String reason;       // guide 로 대신한 이유
		public long ms;             // 모델을 기다린 시간
		public long searchMs;       // 안내를 찾는 데 걸린 시간 (의미 검색이면 질문을 벡터로 바꾸는 시간 포함)
		public double sim = -1;     // 의미 유사도 (쓰지 않았으면 -1)
	}

	private ChatbotConfig cfg;
	private GuideStore store;
	private OllamaClient ollama;
	private AnswerGuard guard = new AnswerGuard();
	private Retriever retriever;

	public ChatbotService(ChatbotConfig cfg, GuideStore store, OllamaClient ollama) {
		this.cfg = cfg;
		this.store = store;
		this.ollama = ollama;
		this.retriever = new Retriever(cfg, store, ollama);
	}

	/**
	 * 서버가 켜질 때 미리 해 둔다 — 안내를 의미 벡터로 만들고, 임베딩 모델과 답변 모델을 메모리에 올린다.
	 * 안 해 두면 맨 처음 질문이 30~40초 걸린다. 실패해도(Ollama 가 꺼져 있어도) 첫 질문 때 다시 시도하므로 조용히 넘어간다.
	 */
	public void warmUp() {
		long t0 = System.currentTimeMillis();
		try { retriever.search("워밍업", null); } catch (Exception e) { }
		try { ollama.chat("한 단어로 답한다.", "안녕", 5); } catch (Exception e) { }
		System.out.println("[chatbot] 준비 끝 (" + (System.currentTimeMillis() - t0) / 1000 + "초)");
	}

	public static final String NO_ANSWER =
		"그 내용은 안내서에 없어서 잘 모르겠습니다. "
		+ "'돌봄 요청서는 어떻게 써?', '대화방은 어디서 열어?'처럼 케어쉐어 이용 방법을 물어봐 주세요.";

	public Result ask(String q, String role) {
		Result r = new Result();
		long ts = System.currentTimeMillis();
		GuideStore.Hit hit = retriever.search(q, role);
		r.searchMs = System.currentTimeMillis() - ts;
		if (hit == null) { r.answer = NO_ANSWER; r.source = "none"; return r; }

		GuideChunk top = hit.chunk;
		r.chunk = top;
		r.score = hit.score;
		r.sim = hit.sim;

		long t0 = System.currentTimeMillis();
		if ("generate".equals(cfg.str("answer.mode", "extract"))) generate(q, role, top, r);
		else extract(q, top, r);
		r.ms = System.currentTimeMillis() - t0;
		if (r.reason != null) System.out.println("[chatbot] " + r.source + " (" + r.reason + ")");
		return r;
	}

	/** 안내서의 문장 중 질문에 필요한 것만 모델이 번호로 고른다. 실패하면 설명 전체를 보여 준다. */
	private void extract(String q, GuideChunk top, Result r) {
		List<String> sents = sentences(top.answer);
		r.answer = top.answer;
		r.source = "guide";
		if (sents.size() <= 1) return;                       // 고를 것이 없다

		StringBuilder list = new StringBuilder();
		for (int i = 0; i < sents.size(); i++) list.append(i + 1).append(". ").append(sents.get(i)).append("\n");
		String system = "너는 웹사이트 사용법 안내 도우미다. 아래 [문장 목록]에서 사용자의 질문에 답하는 데 필요한 문장의 번호를 모두 골라 "
			+ "쉼표로 답한다. 번호 외의 말은 쓰지 않는다.\n"
			+ "규칙:\n"
			+ "1. 질문이 '어떻게', '어디서', '방법'을 묻는 것이면, 누르는 곳과 순서를 설명하는 문장은 빠뜨리지 말고 모두 고른다.\n"
			+ "2. 질문과 상관없는 예외나 부가 설명 문장은 고르지 않는다.\n"
			+ "예: 질문이 '비밀번호는 어떻게 바꿔요?'이고 3번이 비밀번호를 바꾸는 방법이면 답은 3\n\n[문장 목록]\n" + list;
		try {
			String out = ollama.chat(system, "질문: " + q, 20);
			List<Integer> pick = new ArrayList<Integer>();
			java.util.regex.Matcher m = java.util.regex.Pattern.compile("\\d+").matcher(out);
			while (m.find()) {
				int n = Integer.parseInt(m.group());
				if (n >= 1 && n <= sents.size() && !pick.contains(n)) pick.add(n);
			}
			if (pick.isEmpty()) { r.reason = "문장 번호를 읽지 못함 : " + out; return; }
			java.util.Collections.sort(pick);
			StringBuilder sb = new StringBuilder();
			for (int n : pick) { if (sb.length() > 0) sb.append(' '); sb.append(sents.get(n - 1)); }
			r.answer = sb.toString();
			r.source = "extract";
		} catch (Exception e) {
			r.reason = "모델 호출 실패 : " + e.getMessage();
		}
	}

	/** 모델이 문장을 새로 쓴다. AnswerGuard 를 통과하지 못하면 안내서 설명 전체로 대신한다. */
	private void generate(String q, String role, GuideChunk top, Result r) {
		r.answer = top.answer;
		r.source = "guide";
		try {
			String out = ollama.chat(systemPrompt(role, top), q);
			String bad = guard.check(out, top, store.corpus(), q);
			if (bad == null) { r.answer = out; r.source = "model"; }
			else r.reason = bad;
		} catch (Exception e) {
			r.reason = "모델 호출 실패 : " + e.getMessage();
		}
	}

	/** 설명을 문장으로 나눈다 ('. ' '? ' 뒤에서 자른다) */
	static List<String> sentences(String text) {
		List<String> out = new ArrayList<String>();
		for (String s : text.split("(?<=[.?!])\\s+")) {
			s = s.trim();
			if (!s.isEmpty()) out.add(s);
		}
		return out;
	}

	/** 모델에게 주는 지시. 안내서의 말을 그대로 쓰게 하고, '모르겠다'는 말은 시키지 않는다(그 판단은 검색이 이미 했다). */
	private String systemPrompt(String role, GuideChunk top) {
		StringBuilder sb = new StringBuilder();
		sb.append("너는 '케어쉐어' 웹사이트의 사용법 안내 도우미다.\n");
		sb.append("규칙:\n");
		sb.append("1. 아래 [안내서]에 적힌 내용만 사용해서 한국어로 답한다. 안내서에 없는 내용을 덧붙이지 않는다.\n");
		sb.append("2. 메뉴와 버튼 이름, 단어는 [안내서]에 적힌 그대로 한 글자도 바꾸지 않고 쓴다. 메뉴와 버튼 이름은 작은따옴표로 감싼다.\n");
		sb.append("3. 질문에 맞는 부분만 골라 친절하게 3~5문장으로 답한다. 순서가 있으면 1) 2) 3) 으로 나누되, 안내서에 없는 단계는 만들지 않는다.\n");
		sb.append("4. 답할 수 없다거나 안내서에 없다는 말은 쓰지 않는다.\n");
		sb.append("5. 사용자 유형: ").append(roleName(role)).append("\n\n");
		sb.append("[안내서]\n").append(top.title).append(": ").append(top.answer).append("\n");
		return sb.toString();
	}

	private String roleName(String role) {
		if (role == null) return "로그인 전";
		switch (role) {
			case "USER":      return "보호자";
			case "CAREGIVER": return "돌보미";
			case "AGENCY":    return "기관";
			case "ADMIN":     return "관리자";
			default:          return role;
		}
	}
}
