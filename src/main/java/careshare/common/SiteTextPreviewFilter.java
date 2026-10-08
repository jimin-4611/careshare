package careshare.common;

import java.io.IOException;
import java.util.Enumeration;
import java.util.HashMap;
import java.util.HashSet;

import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletContext;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletRequestWrapper;
import jakarta.servlet.http.HttpSession;

/**
 * 관리자 문구 수정 탭의 "그 회원 화면으로 보기"   담당 : 케어 ① (팀장)   10월 7일
 *
 * 돌보미 마이페이지, 대화방, 기관 신청 관리처럼 관리자는 들어갈 수 없는 화면에도 문구가 있다.
 * 관리자 문구 수정 탭은 그런 화면을 주소 끝에 stxAs=회원아이디 를 붙여 띄운다.
 * 이 필터는 그 요청 하나만, 화면이 보는 로그인 정보(idKey · typeKey · nameKey · guKey)를
 * 그 회원 것으로 바꿔서 보여 준다. 관리자의 실제 로그인은 그대로다.
 *
 * ── 진짜 관리자로 로그인했을 때만, 화면을 여는 GET 요청에서만 동작한다.
 *    저장 · 처리(xxxProc.jsp)와 POST 요청은 언제나 관리자 본인으로 처리된다.
 *    그래서 그 회원 이름으로 무엇을 저장하거나 보내는 일은 생기지 않는다.
 * ── 화면이 세션에 무엇을 적어도(예 keepPost) 이 요청 안에서만 보이고 관리자 세션에는 남지 않는다.
 * ── 이 동안에는 PageText 가 문구를 점선 칸으로 감싸고, siteTextEdit.jspf 가 고치는 창을 붙인다.
 */
/* /share/agencyJoin 은 기관 가입 신청 화면을 여는 서블릿이다. 서블릿이 회원을 확인한 뒤 agencyJoin.jsp 로 넘기므로
   그 주소도 감싸야 "가입 신청 전 기관" 화면으로 띄울 수 있다 (10월 8일 추가) */
@WebFilter(urlPatterns = {"*.jsp", "/share/agencyJoin"})
public class SiteTextPreviewFilter implements Filter {

	public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
			throws IOException, ServletException {

		HttpServletRequest req = (HttpServletRequest) request;

		/* 처리 파일인지는 getServletPath 로 본다. getRequestURI 는 "boardProc.jsp;x" 처럼
		   주소 뒤에 붙인 값이 그대로 남아 Proc.jsp 로 끝나지 않게 만들 수 있다 (10월 8일 수정) */
		if (!"GET".equals(req.getMethod()) || req.getServletPath().endsWith("Proc.jsp")) {
			chain.doFilter(request, response);
			return;
		}
		String asId = req.getParameter("stxAs");
		HttpSession real = (asId == null) ? null : req.getSession(false);
		if (real == null || !"ADMIN".equals(real.getAttribute("typeKey"))) {
			chain.doFilter(request, response);
			return;
		}
		MemberBean member = new MemberMgr().getMember(asId);
		if (member == null || "ADMIN".equals(member.getMemberType())) {
			chain.doFilter(request, response);
			return;
		}

		HashMap<String, Object> as = new HashMap<String, Object>();
		as.put("idKey",   member.getMemberId());
		as.put("typeKey", member.getMemberType());
		as.put("nameKey", member.getName());
		as.put("guKey",   member.getGu());
		final HttpSession view = new ViewSession(real, as);

		HttpServletRequestWrapper wrap = new HttpServletRequestWrapper(req) {
			public HttpSession getSession() { return view; }
			public HttpSession getSession(boolean create) { return view; }
		};

		PageText.setPreview(true);
		try {
			chain.doFilter(wrap, response);
		} finally {
			PageText.setPreview(false);
		}
	}

	/**
	 * 관리자 세션 위에 그 회원의 로그인 정보를 덮어 보여 주는 세션.
	 * 읽기는 덮은 값 → 관리자 세션 순서로 찾고, 쓰기 · 지우기는 덮은 값에만 한다.
	 */
	static class ViewSession implements HttpSession {

		private HttpSession real;
		private HashMap<String, Object> as;
		private HashSet<String> removed = new HashSet<String>();

		ViewSession(HttpSession real, HashMap<String, Object> as) {
			this.real = real;
			this.as   = as;
		}

		public Object getAttribute(String name) {
			if (as.containsKey(name)) return as.get(name);
			if (removed.contains(name)) return null;
			return real.getAttribute(name);
		}
		public void setAttribute(String name, Object value) {
			if (value == null) { removeAttribute(name); return; }
			as.put(name, value);
			removed.remove(name);
		}
		public void removeAttribute(String name) {
			as.remove(name);
			removed.add(name);
		}
		/* 관리자 로그인이 풀리면 안 되므로 아무것도 하지 않는다 */
		public void invalidate() { }

		public Enumeration<String> getAttributeNames() { return real.getAttributeNames(); }
		public long getCreationTime() { return real.getCreationTime(); }
		public String getId() { return real.getId(); }
		public long getLastAccessedTime() { return real.getLastAccessedTime(); }
		public ServletContext getServletContext() { return real.getServletContext(); }
		public void setMaxInactiveInterval(int interval) { }
		public int getMaxInactiveInterval() { return real.getMaxInactiveInterval(); }
		public boolean isNew() { return false; }
	}
}
