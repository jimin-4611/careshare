<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%!
	/* 막혔을 때 이유를 알리고 가입 화면으로 되돌린다 (10월 6일 추가).
	   history.back() 이라 적어 둔 값이 그대로 남는다. 비밀번호 칸만 브라우저가 비운다 */
	static String back(String msg) {
		return "<script>alert('" + msg + "'); history.back();</script>";
	}
%>
<%
/* ════════════════════════════════════════════════════════════════
   회원가입 처리      담당 : 케어 ① (팀장)
   기능 : MEM-01, MEM-02, MEM-06(돌봄 대상) / 테이블 : member, member_option
   10월 7일 (B-12) : 보호자는 돌봄 대상을 한 분 이상 골라야 한다. 장기요양등급 보유 여부는 동의하고 고른 경우에만 저장한다.

   한글이 깨지면 EncodingFilter 가 걸려 있는지 확인한다.
   careshare.common.EncodingFilter 에 @WebFilter("/*") 가 붙어 있어서
   여기서 setCharacterEncoding 을 따로 부르지 않아도 된다.

   ★ 저장 전에 값을 서버에서 한 번 더 본다 (10월 6일 추가)
     화면의 required 나 중복 확인은 건너뛸 수 있다. 칸 길이를 넘으면 저장이 실패하는데,
     예전에는 실패해도 "가입이 끝났습니다" 로 넘어갔다. 막히면 이유를 알리고 되돌린다.
   ════════════════════════════════════════════════════════════════ */

MemberMgr mgr = new MemberMgr();

String memberId = request.getParameter("member_id");
String passwd   = request.getParameter("passwd");
String name     = request.getParameter("name")  == null ? "" : request.getParameter("name").trim();
String phone    = request.getParameter("phone") == null ? "" : request.getParameter("phone").trim();
String email    = request.getParameter("email") == null ? "" : request.getParameter("email").trim();
String zipcode  = request.getParameter("zipcode");
String address2 = request.getParameter("address2");
String tEtc     = request.getParameter("target_etc");

/* 필수 값과 칸 길이 (member 표 : 아이디 20 · 이름 30 · 연락처 20 · 이메일 50 · 주소 100) */
String err = null;
if (memberId == null || !memberId.matches("[A-Za-z0-9_]{4,20}"))
	err = "아이디는 영문·숫자 4~20자로 적어 주세요.";
else if (passwd == null || passwd.length() < 4 || passwd.length() > 50)
	err = "비밀번호는 4~50자로 적어 주세요.";
else if (name.length() == 0 || name.length() > 30)
	err = "이름을 적어 주세요. (30자까지)";
else if (!phone.matches("[0-9-]{9,20}"))
	err = "전화번호를 숫자와 - 로 적어 주세요. 예 : 010-1234-5678";
else if (email.length() > 50 || (email.length() > 0 && email.indexOf('@') < 1))
	err = "이메일 주소를 다시 확인해 주세요.";
else if (zipcode != null && zipcode.length() > 5)
	err = "주소 찾기로 주소를 다시 넣어 주세요.";
else if (address2 != null && address2.length() > 100)
	err = "상세 주소는 100자까지 적을 수 있습니다.";
else if (tEtc != null && tEtc.length() > 50)
	err = "돌봄 대상 기타는 50자까지 적을 수 있습니다.";
if (err != null) {
	out.println(back(err));
	return;
}

/* 화면에서 중복 확인을 했더라도 여기서 한 번 더 본다.
   화면의 확인은 건너뛸 수 있기 때문이다. */
if (mgr.duplicationId(memberId)) {
	response.sendRedirect(request.getContextPath() + "/member/join.jsp?err=dup");
	return;
}

/* 회원 유형은 세 가지만 받는다. 값을 그대로 넣으면 요청을 고쳐서
   member_type=ADMIN 으로 관리자 계정을 만들 수 있다. */
String type = request.getParameter("member_type");
if (!"CAREGIVER".equals(type) && !"AGENCY".equals(type)) type = "USER";

/* 보호자는 돌봄이 필요한 분을 한 분 이상 고른다 (MEM-01 "이용자는 돌봄 대상을 하나 이상 선택", 10월 7일 추가)
   커뮤니티 홈 맞춤 글과 돌봄 찾기 홈 맞춤 돌보미가 이 값을 쓴다 */
if ("USER".equals(type)) {
	boolean anyTarget = false;
	String[] targets = request.getParameterValues("target");
	if (targets != null) {
		for (String t : targets) {
			if ("SENIOR".equals(t) || "DISABLED".equals(t) || "INFANT".equals(t) || "ETC".equals(t)) anyTarget = true;
		}
	}
	if (!anyTarget) {
		out.println(back("돌봄이 필요한 분을 한 분 이상 골라 주세요."));
		return;
	}
}

MemberBean bean = new MemberBean();
bean.setMemberId(memberId);
bean.setPasswd(request.getParameter("passwd"));          // 평문을 넣는다. Mgr 안에서 sha2 로 바뀐다
bean.setMemberType(type);
bean.setName(name);
bean.setPhone(phone);
bean.setEmail("".equals(email) ? null : email);
bean.setZipcode(request.getParameter("zipcode"));
bean.setAddr1(request.getParameter("address1"));
bean.setAddr2(request.getParameter("address2"));
/* 장기요양등급 — 보호자가 동의하고 고른 경우에만 Y. 나머지는 모두 N (설계서 MEM-01 "별도 동의 시에만 저장") */
bean.setCareGradeYn("USER".equals(type) && "Y".equals(request.getParameter("care_grade_yn")) ? "Y" : "N");

/* 활동 지역(gu)은 주소에서 뽑아 둔다.
   나중에 지역으로 찾을 때마다 주소를 잘라 보면 느리다. */
String addr1 = request.getParameter("address1");
String gu = "";
if (addr1 != null) {
	for (String g : new String[]{"강서구","금정구","기장군","남구","동구","동래구","부산진구",
	                             "북구","사상구","사하구","서구","수영구","연제구","영도구",
	                             "중구","해운대구"}) {
		if (addr1.contains(g)) { gu = g; break; }
	}
}
bean.setGu(gu);

/* 주소는 부산 16개 구·군 안이어야 한다 (MEM-01). 구를 못 뽑으면 지역 추천·필터에서 빠진다 */
if ("".equals(gu)) {
	out.println(back("주소 찾기로 부산광역시 안의 주소를 넣어 주세요."));
	return;
}

mgr.insertMember(bean);

/* 정말 들어갔는지 본다. insertMember 는 실패해도 알려 주지 않으므로,
   방금 적은 비밀번호로 로그인이 되는지로 확인한다 (같은 아이디로 동시에 가입한 경우도 여기서 걸린다) */
if (mgr.loginMember(memberId, passwd) != 2) {
	out.println(back("가입하지 못했습니다. 잠시 뒤 다시 눌러 주세요."));
	return;
}

/* 보호자가 고른 돌봄 대상 (MEM-06) */
if ("USER".equals(type)) {
	mgr.saveTarget(memberId, request.getParameterValues("target"), request.getParameter("target_etc"));
}

/* 돌보미·기관은 가입하자마자 등록 화면(3 · 13)으로 이어진다.
   두 화면 모두 로그인이 필요하므로 여기서 바로 로그인시켜 둔다.
   (로그인시키지 않으면 등록 화면이 로그인 화면으로 되돌려 보낸다)
   세션 이름은 loginProc.jsp 와 똑같이 맞춘다. */
if ("CAREGIVER".equals(type) || "AGENCY".equals(type)) {
	MemberBean me = mgr.getMember(memberId);
	if (me != null) {
		request.changeSessionId();          // 로그인할 때 세션 번호를 바꾼다 (loginProc 와 같다, 10월 6일 추가)
		session.setAttribute("idKey",   me.getMemberId());
		session.setAttribute("typeKey", me.getMemberType());
		session.setAttribute("nameKey", me.getName());
		session.setAttribute("guKey",   me.getGu());
		LoginSessionListener.login(me.getMemberId(), session);   // 중복 로그인 막기 (loginProc 와 같다)
	}
}

/* 유형에 따라 다음 화면이 다르다 */
if ("CAREGIVER".equals(type)) {
	response.sendRedirect(request.getContextPath() + "/member/caregiverJoin.jsp");
} else if ("AGENCY".equals(type)) {
	response.sendRedirect(request.getContextPath() + "/member/agencyJoin.jsp");
} else {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?join=ok");
}
%>
