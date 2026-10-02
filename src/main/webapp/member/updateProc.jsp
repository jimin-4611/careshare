<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   회원 정보 수정 처리      담당 : 케어 ① (팀장)
   기능 : MEM-05 / 테이블 : member

   ★ 화면이 없는 처리 파일이다. top.jsp 를 넣지 않고 HTML 도 출력하지 않는다.
   ════════════════════════════════════════════════════════════════ */

/* 남의 정보를 고치지 못하게 세션의 아이디로만 작업한다.
   화면에서 넘어온 member_id 는 믿지 않는다. */
String loginId = (String) session.getAttribute("idKey");
if (loginId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

MemberMgr mgr = new MemberMgr();

/* ★ 먼저 지금 값을 읽어 온다.
   updateMember 는 name·phone·email·zipcode·addr1·addr2·gu 일곱 칸을 한꺼번에 고친다.
   화면에서 주소는 읽기 전용이라 zipcode·addr1·gu 가 넘어오지 않는데,
   빈 bean 을 그대로 넘기면 그 세 칸이 null 로 지워진다.
   그래서 지금 값을 채워 두고 화면에서 온 것만 덮어쓴다. */
MemberBean bean = mgr.getMember(loginId);

bean.setName(request.getParameter("name"));
bean.setPhone(request.getParameter("phone"));
bean.setEmail(request.getParameter("email"));
bean.setAddr2(request.getParameter("addr2"));

/* 등급 보유 여부 (MEM-05). 체크를 풀면 파라미터 자체가 안 넘어오므로
   값이 있는지로 Y/N 을 정한다. 체크를 푸는 것도 저장돼야 한다 */
bean.setCareGradeYn("Y".equals(request.getParameter("care_grade_yn")) ? "Y" : "N");

/* 주소를 다시 찾은 경우에만 세 칸을 바꾼다 */
if (request.getParameter("zipcode") != null
 && !"".equals(request.getParameter("zipcode"))) {
	bean.setZipcode(request.getParameter("zipcode"));
	bean.setAddr1(request.getParameter("addr1"));
	bean.setGu(request.getParameter("gu"));
}

mgr.updateMember(bean);

/* 헤더(top.jsp)가 읽는 값도 같이 고쳐야 화면 위쪽 이름이 바로 바뀐다 */
session.setAttribute("nameKey", bean.getName());
session.setAttribute("guKey",   bean.getGu());

response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=info&msg=1");
%>
