package careshare.chatbot;

import java.io.File;
import java.io.IOException;
import java.util.ArrayList;
import java.util.List;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

/**
 * 사용법 안내 챗봇 — 질문을 받아 안내서에서 맞는 조각을 찾고, 로컬 LLM 이 말로 풀어 답한다.
 *
 *   POST /chatbot/ask      q=질문
 *   응답  {"answer":"...", "matched":"찾은 안내 제목", "steps":[{"page","selector","text"}]}
 *
 * 설계 원칙 : 모델이 틀려도 화면 안내는 틀리지 않게 한다.
 *   · 어디를 누르는지(steps)는 모델이 아니라 안내서에서 그대로 가져온다.
 *   · 안내서에서 맞는 조각을 못 찾으면 모델을 부르지 않고 "모르겠습니다"로 답한다 (지어내기 방지).
 *   · Ollama 가 꺼져 있거나 느리면 안내서의 설명을 그대로 답한다.
 */
@WebServlet(urlPatterns = "/chatbot/ask", loadOnStartup = 1)
public class ChatbotServlet extends HttpServlet {

	private static final long serialVersionUID = 1L;

	private ChatbotConfig cfg;
	private GuideStore store;
	private OllamaClient ollama;
	private ChatbotService service;

	@Override
	public void init() throws ServletException {
		File base = new File(getServletContext().getRealPath("/WEB-INF/chatbot"));
		cfg    = new ChatbotConfig(new File(base, "chatbot.properties"));
		store  = new GuideStore(new File(base, "guide"));
		ollama = new OllamaClient(cfg);
		service = new ChatbotService(cfg, store, ollama);

		/* 서버가 켜지는 것을 막지 않도록 다른 줄기에서 미리 준비한다 */
		Thread warm = new Thread(new Runnable() { public void run() { service.warmUp(); } }, "chatbot-warmup");
		warm.setDaemon(true);
		warm.start();
	}

	@Override
	protected void doPost(HttpServletRequest req, HttpServletResponse res) throws IOException {
		res.setContentType("application/json; charset=UTF-8");

		String q = req.getParameter("q");
		q = (q == null) ? "" : q.trim();
		if (q.isEmpty()) { send(res, 400, "질문을 입력해 주세요.", null, null, null); return; }
		if (q.length() > cfg.num("limit.question_chars", 200)) {
			send(res, 400, "질문은 " + cfg.num("limit.question_chars", 200) + "자 이내로 적어 주세요.", null, null, null);
			return;
		}
		if (tooMany(req.getSession(true))) {
			send(res, 429, "질문이 너무 잦습니다. 잠시 뒤에 다시 물어봐 주세요.", null, null, null);
			return;
		}

		String role = (String) req.getSession().getAttribute("typeKey");   // 로그인 전에는 null
		ChatbotService.Result r = service.ask(q, role);
		send(res, 200, r.answer, r.chunk, req.getContextPath(), r.source);
	}

	/** 세션 하나가 1분에 물을 수 있는 횟수를 넘었는가 */
	@SuppressWarnings("unchecked")
	private boolean tooMany(HttpSession session) {
		int limit = cfg.num("limit.per_minute", 15);
		long now = System.currentTimeMillis();
		synchronized (session) {
			List<Long> log = (List<Long>) session.getAttribute("chatbotLog");
			if (log == null) { log = new ArrayList<Long>(); session.setAttribute("chatbotLog", log); }
			log.removeIf(t -> now - t > 60000);
			if (log.size() >= limit) return true;
			log.add(now);
			return false;
		}
	}

	private void send(HttpServletResponse res, int status, String answer, GuideChunk top, String ctx, String source)
			throws IOException {
		res.setStatus(status);
		StringBuilder sb = new StringBuilder("{");
		sb.append("\"answer\":").append(OllamaClient.q(answer));
		sb.append(",\"matched\":").append(top == null ? "null" : OllamaClient.q(top.title));
		sb.append(",\"source\":").append(source == null ? "null" : OllamaClient.q(source));
		sb.append(",\"steps\":[");
		if (top != null) {
			for (int i = 0; i < top.steps.size(); i++) {
				GuideChunk.Step st = top.steps.get(i);
				if (i > 0) sb.append(',');
				sb.append("{\"page\":").append(OllamaClient.q("*".equals(st.page) ? "*" : ctx + st.page))
				  .append(",\"selector\":").append(OllamaClient.q(st.selector))
				  .append(",\"text\":").append(OllamaClient.q(st.text)).append('}');
			}
		}
		sb.append("]}");
		res.getWriter().write(sb.toString());
	}
}
