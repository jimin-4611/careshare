<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%!
	/* ── 저장 전 검사에 쓰는 도구 (10월 6일 추가) ── */
	static String nz(String v) { return v == null ? "" : v; }
	/* 비어 있거나 max 글자 이하면 통과. DB 칸 길이를 넘으면 저장이 통째로 실패한다 */
	static boolean fits(String v, int max) { return v == null || v.length() <= max; }
	static boolean oneOf(String v, String[] list) {
		for (int i = 0; i < list.length; i++) if (list[i].equals(v)) return true;
		return false;
	}
	/* yyyy-MM-dd 날짜로 바꾼다. 형식이 틀리면 null */
	static java.time.LocalDate toDate(String v) {
		try { return java.time.LocalDate.parse(v); } catch (Exception e2) { return null; }
	}
	/* 30분 단위 시각(HH:mm)인지 — 화면의 시각 목록과 같다 */
	static boolean isHalfHour(String v) { return v != null && v.matches("([01][0-9]|2[0-3]):(00|30)"); }
	static Vector<String> toVec(String[] arr) {
		Vector<String> v = new Vector<String>();
		if (arr != null) for (int i = 0; i < arr.length; i++) v.add(arr[i]);
		return v;
	}
%>
<%
/* ════════════════════════════════════════════════════════════════
   요청서 작성·수정·취소 처리      담당 : 케어 ① (팀장)
   기능 : MAT-01 ~ MAT-03, MAT-14 / 테이블 : care_request, request_option, care_link, recommend
     act=cancel 이면 취소, request_no 가 있으면 고치기, 둘 다 없으면 새로 넣는다.

   ★ 여기서 놓치면 안 되는 것
     요청서를 저장하거나 고친 뒤에는 반드시 추천을 다시 돌린다.
     조건이 바뀌었는데 예전 추천이 그대로 남아 있으면 엉뚱한 사람이 뜬다.
   ★ 저장 전에 값을 서버에서 한 번 더 본다 (10월 6일 추가)
     화면의 검사는 건너뛸 수 있다. 칸 길이를 넘거나 형식이 틀린 값이 들어가면 저장이 실패하는데,
     예전에는 그것을 모르고 번호 0 으로 다음 단계를 진행해서 적은 내용이 모두 사라졌다.
     막히면 적은 값을 그대로 들고 작성 화면(requestForm.jsp)으로 돌아간다. 화면이 값을 다시 채운다.
   ════════════════════════════════════════════════════════════════ */

if (session.getAttribute("idKey") == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

RequestMgr   mgr = new RequestMgr();
RecommendMgr rec = new RecommendMgr();

/* ── 요청서 취소 (MAT-03) ─────────────────────────────────────
   마이페이지의 취소 버튼이 act=cancel 로 부른다.
   모집 중인 본인 요청서만 취소된다. 조건은 cancelRequest 의 SQL 이 본다. */
if ("cancel".equals(request.getParameter("act"))) {
	int cancelNo = 0;
	try { cancelNo = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e2) {}

	/* 서버에서 한 번 더 본다. 화면의 버튼은 모집 중일 때만 나오지만 주소로 직접 부를 수 있다. */
	CareRequestBean old = mgr.getRequest(cancelNo);
	boolean done = old != null
	            && old.getMemberId().equals(session.getAttribute("idKey"))
	            && "RECRUIT".equals(old.getStatus());

	if (done) {
		/* 사유 칸은 200자다. 넘으면 저장이 실패하므로 잘라서 넣는다 (10월 8일 수정) */
		String why = request.getParameter("cancel_reason");
		if (why != null && why.trim().length() > 200) why = why.trim().substring(0, 200);
		mgr.cancelRequest(cancelNo, (String)session.getAttribute("idKey"), why);
		/* 정말 취소됐는지 다시 읽어 본다. 실패했는데 "취소했습니다" 로 안내하지 않게 (10월 8일 수정) */
		CareRequestBean after = mgr.getRequest(cancelNo);
		done = after != null && "CANCELED".equals(after.getStatus());
		/* 끝난 요청서에 추천이 남아 있으면 돌보미 쪽 화면에 헛걸음이 생긴다 (기능 설계서 3.6) */
		if (done) rec.deleteRecommend(cancelNo);
	}

	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=request&msg=" + (done ? "c1" : "c0"));
	return;
}

String no = request.getParameter("request_no");
boolean isEdit = (no != null && !"".equals(no));
int requestNo = 0;

/* 고치기 — 본인의 모집 중 요청서만 고칠 수 있다 (MAT-03 : 매칭 확정 전).
   updateRequest 는 아이디를 보지만 deleteOption 은 번호만 보므로,
   여기서 막지 않으면 남의 요청서의 선택 항목이 지워진다. */
if (isEdit) {
	try { requestNo = Integer.parseInt(no); } catch (Exception e2) { requestNo = 0; }
	CareRequestBean old = mgr.getRequest(requestNo);
	if (old == null || !old.getMemberId().equals(session.getAttribute("idKey"))
	    || !"RECRUIT".equals(old.getStatus())) {
		response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=request&msg=e0");
		return;
	}
}

/* 매칭 신뢰 등급이 제한(LIMITED)이면 새 요청서를 쓸 수 없다 (TRS-04, 기능 설계서 5.3) */
if (!isEdit) {
	MemberBean me = new MemberMgr().getMember((String) session.getAttribute("idKey"));
	if (me != null && "LIMITED".equals(me.getMatchGrade())) {
		out.println("<script>alert('매칭 신뢰 등급이 제한이라 지금은 요청서를 쓰실 수 없습니다. 마이페이지의 신뢰 등급에서 이유를 확인해 주세요.');"
		          + "location.replace('" + request.getContextPath() + "/mypage/index.jsp?tab=trust');</script>");
		return;
	}
}

CareRequestBean bean = new CareRequestBean();
bean.setMemberId((String)session.getAttribute("idKey"));
bean.setTargetType(request.getParameter("target"));
bean.setTargetEtc(request.getParameter("target_etc"));
bean.setAgeRange(request.getParameter("age_range"));
bean.setTargetGender(request.getParameter("target_gender"));
bean.setMobility(request.getParameter("mobility"));
bean.setMobilityEtc(request.getParameter("mobility_etc"));
bean.setGu(request.getParameter("gu"));
bean.setDong(request.getParameter("dong"));
bean.setCareType(request.getParameter("care_type"));
bean.setCareTypeEtc(request.getParameter("care_type_etc"));
bean.setStartDate(request.getParameter("start_date"));

/* 하루짜리 돌봄은 종료일을 받지 않는다. 빈 문자열을 넣으면 날짜 칸에서 오류가 난다. */
String endDate = request.getParameter("end_date");
bean.setEndDate((endDate == null || "".equals(endDate)) ? null : endDate);

bean.setDayBit(request.getParameter("day_bit"));
bean.setStartTime(request.getParameter("start_time"));
bean.setEndTime(request.getParameter("end_time"));

/* 금액을 비워 두거나 "협의 가능"에 체크하면 0 으로 넣는다 */
int pay = 0;
try { pay = Integer.parseInt(request.getParameter("pay")); } catch (Exception e2) {}
bean.setPay(pay);
bean.setPayNego(request.getParameter("pay_nego") != null ? "Y" : "N");

bean.setPrefGender(request.getParameter("pref_gender"));
bean.setPrefCert(request.getParameter("pref_cert"));
bean.setEtcCondition(request.getParameter("etc_condition"));
bean.setSituation(request.getParameter("situation"));
/* 화면의 hidden 칸은 늘 Y 나 N 을 담아 보낸다. 값이 있는지만 보면 끄고 저장해도 Y 가 된다. */
bean.setOfferYn("N".equals(request.getParameter("offer_yn")) ? "N" : "Y");

/* 여러 개를 고르는 값은 화면에서 쉼표로 묶어 hidden 에 담아 보낸다 */
String helpList = request.getParameter("help_list");
String tagList  = request.getParameter("tag_list");
String[] helps = (helpList == null || "".equals(helpList)) ? null : helpList.split(",");
String[] tags  = (tagList  == null || "".equals(tagList))  ? null : tagList.split(",");

/* 필요한 도움 "기타" 에 직접 적은 말 (10월 6일 추가. 전에는 읽지 않아 사라졌다) */
String helpEtc = request.getParameter("help_etc");
if (helpEtc != null) helpEtc = helpEtc.trim();
boolean helpHasEtc = toVec(helps).contains("기타");

/* ── 값 검사 ── 첫 번째로 걸린 것 하나만 알려 준다 */
String err = null;
String[] GU = { "해운대구", "수영구", "남구", "동래구", "부산진구", "연제구", "금정구", "북구",
                "사상구", "사하구", "강서구", "영도구", "중구", "동구", "서구", "기장군" };
java.time.LocalDate sDate = toDate(bean.getStartDate());
java.time.LocalDate eDate = (bean.getEndDate() == null) ? null : toDate(bean.getEndDate());
String sitText = nz(bean.getSituation()).trim();

if      (!oneOf(bean.getTargetType(), new String[]{ "SENIOR", "DISABLED", "INFANT", "ETC" })) err = "대상 구분을 골라 주세요.";
else if (!fits(bean.getTargetEtc(), 50))       err = "돌봄 대상 기타는 50자까지 적을 수 있습니다.";
else if (!fits(bean.getAgeRange(), 10))        err = "연령대를 다시 골라 주세요.";
else if (!oneOf(nz(bean.getTargetGender()), new String[]{ "", "M", "F" })) err = "성별을 다시 골라 주세요.";
else if (!oneOf(nz(bean.getMobility()), new String[]{ "", "ALONE", "HELP", "WHEEL", "BED", "ETC" })) err = "거동 상태를 다시 골라 주세요.";
else if (!fits(bean.getMobilityEtc(), 50))     err = "거동 상태 기타는 50자까지 적을 수 있습니다.";
else if (!oneOf(bean.getGu(), GU))             err = "구를 골라 주세요. 부산 16개 구·군만 고를 수 있습니다.";
else if (!fits(bean.getDong(), 20))            err = "동은 20자까지 적을 수 있습니다.";
else if (!oneOf(bean.getCareType(), new String[]{ "ONEDAY", "REGULAR", "ETC" })) err = "돌봄 형태를 골라 주세요.";
else if (!fits(bean.getCareTypeEtc(), 50))     err = "돌봄 형태 기타는 50자까지 적을 수 있습니다.";
else if (sDate == null)                        err = "시작일을 골라 주세요.";
else if (sDate.isBefore(java.time.LocalDate.now())) err = "시작일이 지났습니다. 오늘이나 그 뒤 날짜로 골라 주세요.";
else if (bean.getEndDate() != null && eDate == null) err = "종료일을 다시 골라 주세요.";
else if (eDate != null && eDate.isBefore(sDate))     err = "종료일이 시작일보다 앞입니다.";
else if (!nz(bean.getDayBit()).matches("[01]{7}"))   err = "요일을 다시 골라 주세요.";
/* 하루 돌봄이 아니면 요일을 하나 이상 골라야 한다. 요일이 없으면 추천의 일정 점수를 매길 수 없다 (10월 6일 추가) */
else if (!"ONEDAY".equals(bean.getCareType()) && bean.getDayBit().indexOf('1') < 0) err = "요일을 하나 이상 골라 주세요.";
else if (!isHalfHour(bean.getStartTime()) || !isHalfHour(bean.getEndTime())) err = "돌봄 시각을 골라 주세요.";
else if (bean.getStartTime().equals(bean.getEndTime())) err = "시작 시각과 종료 시각이 같습니다. 돌봄은 최대 23시간 30분까지입니다.";
else if (bean.getPay() < 0 || bean.getPay() > 1000000) err = "희망 금액은 0원부터 1,000,000원까지 적을 수 있습니다.";
else if (bean.getPay() % 10 != 0)              err = "희망 금액은 10원 단위로 적어 주세요.";
else if (!oneOf(nz(bean.getPrefGender()), new String[]{ "", "M", "F" })) err = "선호 성별을 다시 골라 주세요.";
else if (!fits(bean.getPrefCert(), 30))        err = "자격 우대를 다시 골라 주세요.";
else if (!fits(bean.getEtcCondition(), 200))   err = "기타 조건은 200자까지 적을 수 있습니다.";
else if (sitText.length() == 0)                err = "상황 설명을 적어 주세요.";
else if (sitText.length() > 2000)              err = "상황 설명은 2,000자까지 적을 수 있습니다.";
else if (!fits(helpEtc, 50))                   err = "필요한 도움 기타는 50자까지 적을 수 있습니다.";
if (err == null && helps != null) {
	for (int i = 0; i < helps.length; i++) if (!fits(helps[i], 30)) err = "필요한 도움을 다시 골라 주세요.";
}
if (err == null && tags != null) {
	for (int i = 0; i < tags.length; i++) if (!fits(tags[i], 10)) err = "상황 태그를 다시 골라 주세요.";
}

/* 하루 돌봄은 그날의 요일만 켜 둔다. 화면에서 요일을 고르지 않으므로 시작일로 정한다 (10월 6일 추가)
   추천(RecommendMgr)도 하루 돌봄은 시작일의 요일로 계산한다 */
if (err == null && "ONEDAY".equals(bean.getCareType())) {
	StringBuffer oneDay = new StringBuffer("0000000");
	oneDay.setCharAt(sDate.getDayOfWeek().getValue() - 1, '1');      // 월=0 … 일=6
	bean.setDayBit(oneDay.toString());
}

/* 새로 넣는 경우 — 저장이 실패하면 번호가 0 으로 남는다. 그대로 진행하지 않는다 */
if (err == null && !isEdit) {
	mgr.insertRequest(bean);
	requestNo = bean.getRequestNo();       // 방금 생긴 번호
	if (requestNo == 0) err = "요청서를 저장하지 못했습니다. 잠시 뒤 다시 눌러 주세요.";
}

/* 막혔으면 적은 값을 들고 작성 화면으로 돌아간다 (forward 라 주소창은 그대로다) */
if (err != null) {
	request.setAttribute("backBean",    bean);
	request.setAttribute("backHelp",    toVec(helps));
	request.setAttribute("backTag",     toVec(tags));
	request.setAttribute("backHelpEtc", nz(helpEtc));
	request.setAttribute("backErr",     err);
	request.getRequestDispatcher("/care/requestForm.jsp").forward(request, response);
	return;
}

if (isEdit) {

	bean.setRequestNo(requestNo);
	mgr.updateRequest(bean);

	/* 고칠 때는 옛 항목을 지우고 새로 넣는다 */
	mgr.deleteOption(requestNo, "HELP");
	mgr.deleteOption(requestNo, "SITUATION");

}

mgr.insertOption(requestNo, "HELP",      helps);
mgr.insertOption(requestNo, "SITUATION", tags);
/* "기타" 를 골랐으면 직접 적은 말을 그 줄에 넣는다 */
if (helpHasEtc) mgr.updateHelpEtc(requestNo, helpEtc);

/* ★ 조건이 정해졌으니 추천을 계산한다.
     고친 경우에도 다시 돌린다. makeRecommend 는 옛 결과를 지우고 새로 넣는다. */
rec.makeRecommend(requestNo);

/* ★ 추천된 돌보미에게 "맞는 요청 등록" 알림 (MAT-04, 기능 설계서 10장. 10월 6일 추가)
     - 새로 쓴 요청서만 보낸다. 고칠 때마다 보내면 같은 요청서 알림이 여러 번 간다.
     - 제안 받기를 켠 요청서만 보낸다. 끈 요청서는 돌보미가 제안할 수 없고
       열린 요청서 목록에도 나오지 않아서, 알림을 받아도 할 수 있는 일이 없다.
     - listRecommend 는 정지·탈퇴·쉬는 중·제한 등급 돌보미를 이미 뺀다.
     - 누르면 제안 화면으로 간다. 위쪽에 "이런 요청서입니다" 로 요청서 내용이 나온다. */
if (!isEdit && "Y".equals(bean.getOfferYn())) {
	Vector<RecommendBean> recList = rec.listRecommend(requestNo, "score");
	AlarmMgr aMgr = new AlarmMgr();
	for (int i = 0; i < recList.size(); i++) {
		AlarmBean a = new AlarmBean();
		a.setMemberId(recList.get(i).getCaregiverId());
		a.setAlarmKind("MATCH");
		a.setContent("내 조건에 맞는 돌봄 요청서가 새로 올라왔습니다. (" + bean.getGu() + ")");
		a.setLinkUrl("/care/offer.jsp?request_no=" + requestNo);
		aMgr.insertAlarm(a);
	}
}

response.sendRedirect(request.getContextPath() + "/care/recommend.jsp?request_no=" + requestNo);
%>
