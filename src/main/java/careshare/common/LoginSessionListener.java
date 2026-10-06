package careshare.common;

import java.util.Iterator;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

import jakarta.servlet.annotation.WebListener;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.HttpSessionEvent;
import jakarta.servlet.http.HttpSessionListener;

/**
 * 중복 로그인 막기 — 나중에 로그인한 쪽을 살리고 먼저 로그인한 쪽을 끊는다   담당 : 케어 ① (팀장)
 *
 * 기능 : MEM-04 보완 (10월 6일 추가, 팀 결정)
 *
 * 아이디 하나에 살아 있는 세션 하나만 기억한다.
 *   - 로그인할 때(loginProc · joinProc) login(아이디, 세션) 을 부른다.
 *     같은 아이디로 열려 있던 세션이 있으면 그 세션을 끊는다(invalidate).
 *     끊긴 쪽은 다음에 화면을 누를 때 로그인이 풀린 상태가 된다.
 *   - 로그아웃·탈퇴·시간 만료로 세션이 끝나면 톰캣이 sessionDestroyed 를 불러 주고, 여기서 지운다.
 *
 * 먼저 로그인한 쪽을 지키는 방식(새 로그인을 거부)은 쓰지 않는다.
 * 로그아웃 없이 브라우저만 닫으면 세션이 끝날 때(30분)까지 본인도 다시 로그인할 수 없기 때문이다.
 *
 * @WebListener 가 붙어 있어서 web.xml 에 등록하지 않아도 톰캣이 알아서 쓴다.
 * 표(DB)는 쓰지 않는다. 톰캣이 다시 올라가면 모두 로그인이 풀리므로 기억할 필요가 없다.
 */
@WebListener
public class LoginSessionListener implements HttpSessionListener {

	/** 아이디 → 그 아이디로 로그인해 있는 세션 */
	private static final Map<String, HttpSession> LOGIN = new ConcurrentHashMap<String, HttpSession>();

	/** 끊어 낸 세션 번호 → 끊은 시각. 끊긴 쪽 화면에 "다른 곳에서 로그인" 안내를 한 번 보여 주는 데 쓴다 */
	private static final Map<String, Long> KICKED = new ConcurrentHashMap<String, Long>();

	/** 안내를 기억해 두는 시간 (1시간). 그 뒤에는 지운다 */
	private static final long KEEP_MS = 60L * 60 * 1000;

	/**
	 * 로그인했을 때 부른다. 같은 아이디의 이전 세션이 있으면 끊는다.
	 * 세션에 idKey 등을 넣은 뒤에 부른다.
	 */
	public static void login(String memberId, HttpSession session) {
		if (memberId == null || session == null) return;
		HttpSession old = LOGIN.put(memberId, session);
		if (old != null && old != session) {
			try {
				KICKED.put(old.getId(), System.currentTimeMillis());
				old.invalidate();
			} catch (IllegalStateException e2) {
				/* 이미 끝난 세션이다. 할 일이 없다 */
			}
		}
		clean();
	}

	/**
	 * 브라우저가 보낸 세션 번호가 다른 곳의 로그인 때문에 끊긴 것인지 본다 (top.jsp 가 부른다).
	 * 한 번 알려 주면 지운다.
	 */
	public static boolean wasKicked(String sessionId) {
		if (sessionId == null) return false;
		return KICKED.remove(sessionId) != null;
	}

	public void sessionCreated(HttpSessionEvent se) {
		/* 할 일 없음. 로그인은 login() 에서 기억한다 */
	}

	/** 로그아웃·탈퇴·시간 만료로 세션이 끝나면 그 세션을 가리키던 줄을 지운다 */
	public void sessionDestroyed(HttpSessionEvent se) {
		HttpSession s = se.getSession();
		Iterator<Map.Entry<String, HttpSession>> it = LOGIN.entrySet().iterator();
		while (it.hasNext()) {
			if (it.next().getValue() == s) it.remove();    // 새 세션으로 바뀐 줄은 남는다
		}
	}

	/* 오래된 안내 기록을 지운다. 끊긴 쪽이 다시 오지 않으면 계속 쌓이기 때문이다 */
	private static void clean() {
		long now = System.currentTimeMillis();
		Iterator<Map.Entry<String, Long>> it = KICKED.entrySet().iterator();
		while (it.hasNext()) {
			if (now - it.next().getValue() > KEEP_MS) it.remove();
		}
	}
}
