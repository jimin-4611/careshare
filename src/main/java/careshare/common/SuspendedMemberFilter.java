package careshare.common;

import java.io.IOException;
import java.io.PrintWriter;

import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

/**
 * 정지 회원이 작성·신청 등 처리용 Proc 를 실행하지 못하게 막는다.
 * 로그인과 회원 정보 수정, 알림 관련 Proc 는 예외로 그대로 통과시킨다.
 */
@WebFilter("*.jsp")
public class SuspendedMemberFilter implements Filter {

	private static final String[] EXCEPT_PATHS = {
		"/member/loginProc.jsp",
		"/member/joinProc.jsp",
		"/member/leaveProc.jsp",
		"/member/passwdProc.jsp",
		"/member/profileProc.jsp",
		"/member/updateProc.jsp",
		"/alarm/alarmProc.jsp",
		"/mypage/alertCancelProc.jsp"
	};

	public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
			throws IOException, ServletException {

		HttpServletRequest req = (HttpServletRequest) request;
		HttpServletResponse res = (HttpServletResponse) response;
		/* 처리 파일인지는 getServletPath 로 본다 (10월 8일 수정, 팀장).
		   getRequestURI 는 "boardProc.jsp;x" 처럼 주소 뒤에 붙인 값이 그대로 남아,
		   Proc.jsp 로 끝나지 않게 만들어 정지 회원이 이 필터를 건너뛸 수 있었다 */
		String path = req.getServletPath();

		if (!path.endsWith("Proc.jsp") || isExceptPath(path)) {
			chain.doFilter(request, response);
			return;
		}

		HttpSession session = req.getSession(false);
		if (session == null) {
			chain.doFilter(request, response);
			return;
		}

		String memberId = (String) session.getAttribute("idKey");
		if (memberId == null) {
			chain.doFilter(request, response);
			return;
		}

		MemberBean member = new MemberMgr().getMember(memberId);
		if (member == null || !"SUSPENDED".equals(member.getStatus())) {
			chain.doFilter(request, response);
			return;
		}

		res.setContentType("text/html; charset=UTF-8");
		res.setCharacterEncoding("UTF-8");
		PrintWriter out = res.getWriter();
		out.print("<script>alert('이용이 정지된 계정입니다.');history.back();</script>");
		return;
	}

	private boolean isExceptPath(String path) {
		for (int i = 0; i < EXCEPT_PATHS.length; i++) {
			if (EXCEPT_PATHS[i].equals(path)) return true;
		}
		return false;
	}
}
