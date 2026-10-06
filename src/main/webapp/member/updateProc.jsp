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

/* ★ 저장 전에 값을 본다 (10월 6일 추가)
     이름을 비운 채 저장되면 마이페이지가 이름 첫 글자를 꺼내다 오류(500)가 났다.
     칸 길이를 넘으면 저장이 실패하는데 "저장했습니다" 가 뜨던 것도 같이 막는다.
     막히면 마이페이지 회원 정보 탭의 안내 상자에 이유를 보여 준다 (msg=v1~v4).
     화면(checkInfo)이 먼저 막으므로 여기까지 오는 일은 드물다. */
String name  = request.getParameter("name")  == null ? "" : request.getParameter("name").trim();
String phone = request.getParameter("phone") == null ? "" : request.getParameter("phone").trim();
String email = request.getParameter("email") == null ? "" : request.getParameter("email").trim();
String addr2 = request.getParameter("addr2") == null ? "" : request.getParameter("addr2").trim();
String err = null;
if (name.length() == 0 || name.length() > 30)  err = "v1";
else if (!phone.matches("[0-9-]{9,20}"))       err = "v2";
else if (email.length() > 50 || (email.length() > 0 && email.indexOf('@') < 1)) err = "v3";
else if (addr2.length() > 100)                 err = "v4";
if (bean == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?err=0");
	return;
}
if (err != null) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=info&msg=" + err);
	return;
}

bean.setName(name);
bean.setPhone(phone);
bean.setEmail("".equals(email) ? null : email);
bean.setAddr2(addr2);

/* 등급 보유 여부 (MEM-05). 체크를 풀면 파라미터 자체가 안 넘어오므로
   값이 있는지로 Y/N 을 정한다. 체크를 푸는 것도 저장돼야 한다 */
bean.setCareGradeYn("Y".equals(request.getParameter("care_grade_yn")) ? "Y" : "N");

/* 주소를 다시 찾은 경우에만 세 칸을 바꾼다 (MEM-05 주소 다시 찾기, 10월 6일 수정)
   구(gu)는 화면에서 받지 않고 가입 때(joinProc)처럼 주소에서 뽑는다.
   화면 값을 믿으면 주소와 다른 구가 저장될 수 있다. 부산 16개 구·군이 아니면 막는다. */
String zip   = request.getParameter("zipcode");
String addr1 = request.getParameter("addr1");
if (zip != null && !"".equals(zip.trim())) {
	String gu = "";
	if (addr1 != null) {
		for (String g : new String[]{"강서구","금정구","기장군","남구","동구","동래구","부산진구",
		                             "북구","사상구","사하구","서구","수영구","연제구","영도구",
		                             "중구","해운대구"}) {
			if (addr1.contains(g)) { gu = g; break; }
		}
	}
	if ("".equals(gu) || zip.trim().length() > 5 || addr1.length() > 100) {     // gu 가 있으면 addr1 은 null 이 아니다
		response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=info&msg=v5");
		return;
	}
	bean.setZipcode(zip.trim());
	bean.setAddr1(addr1);
	bean.setGu(gu);
}

mgr.updateMember(bean);

/* 헤더(top.jsp)가 읽는 값도 같이 고쳐야 화면 위쪽 이름이 바로 바뀐다 */
session.setAttribute("nameKey", bean.getName());
session.setAttribute("guKey",   bean.getGu());

response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=info&msg=1");
%>
