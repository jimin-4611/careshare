package careshare.common;

import java.io.IOException;

import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 중복 로그인으로 끊긴 브라우저를 알아본다   담당 : 케어 ① (팀장)
 *
 * 기능 : MEM-04 보완 (10월 12일 추가)
 *
 * 끊긴 브라우저가 보내는 첫 요청은 화면이 아니라 채팅 말풍선의 5초 확인(chatDock.jsp)인 경우가 많다.
 * 그 JSP 가 빈 새 세션을 만들어 버리면, 다음에 화면을 열 때는 새 세션 번호가 와서
 * "끊긴 세션인지" 를 더 이상 알 수 없었다 (안내가 뜨지 않던 원인).
 * 그래서 어느 JSP 로 오든 맨 앞의 이 필터가 먼저 보고, 끊긴 세션이면 csKicked 쿠키를 남긴다.
 * 화면(inc/top.jsp)은 이 쿠키를 보고 가운데 알림창을 띄운 뒤 메인으로 보낸다.
 *
 * 세션은 만들지 않는다. 브라우저가 보낸 세션 번호만 본다.
 */
@WebFilter("*.jsp")
public class KickedSessionFilter implements Filter {

	public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
			throws IOException, ServletException {

		HttpServletRequest req = (HttpServletRequest) request;
		HttpServletResponse res = (HttpServletResponse) response;

		String sid = req.getRequestedSessionId();
		if (sid != null && !req.isRequestedSessionIdValid() && LoginSessionListener.wasKicked(sid)) {
			Cookie ck = new Cookie("csKicked", "1");
			String path = req.getContextPath();
			ck.setPath(path.isEmpty() ? "/" : path);
			ck.setMaxAge(300);                       // 5분 안에 화면에서 안내하고 지운다
			res.addCookie(ck);
			req.setAttribute("csKicked", Boolean.TRUE);
		}
		chain.doFilter(request, response);
	}
}
