<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   요청서 작성·수정·취소 처리      담당 : 케어 ① (팀장)
   기능 : REQ-01 ~ REQ-05, MAT-01, MAT-03 / 테이블 : care_request, request_option, care_link, recommend
     act=cancel 이면 취소, request_no 가 있으면 고치기, 둘 다 없으면 새로 넣는다.

   ★ 여기서 놓치면 안 되는 것
     요청서를 저장하거나 고친 뒤에는 반드시 추천을 다시 돌린다.
     조건이 바뀌었는데 예전 추천이 그대로 남아 있으면 엉뚱한 사람이 뜬다.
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
		mgr.cancelRequest(cancelNo, (String)session.getAttribute("idKey"),
		                  request.getParameter("cancel_reason"));
		/* 끝난 요청서에 추천이 남아 있으면 돌보미 쪽 화면에 헛걸음이 생긴다 (기능 설계서 3.6) */
		rec.deleteRecommend(cancelNo);
	}

	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=request&msg=" + (done ? "c1" : "c0"));
	return;
}

String no = request.getParameter("request_no");
boolean isEdit = (no != null && !"".equals(no));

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

int requestNo = 0;

if (isEdit) {

	requestNo = Integer.parseInt(no);

	/* 본인의 모집 중 요청서만 고칠 수 있다 (MAT-03 : 매칭 확정 전).
	   updateRequest 는 아이디를 보지만 deleteOption 은 번호만 보므로,
	   여기서 막지 않으면 남의 요청서의 선택 항목이 지워진다. */
	CareRequestBean old = mgr.getRequest(requestNo);
	if (old == null || !old.getMemberId().equals(session.getAttribute("idKey"))
	    || !"RECRUIT".equals(old.getStatus())) {
		response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=request&msg=e0");
		return;
	}

	bean.setRequestNo(requestNo);
	mgr.updateRequest(bean);

	/* 고칠 때는 옛 항목을 지우고 새로 넣는다 */
	mgr.deleteOption(requestNo, "HELP");
	mgr.deleteOption(requestNo, "SITUATION");

} else {

	mgr.insertRequest(bean);
	requestNo = bean.getRequestNo();       // 방금 생긴 번호
}

mgr.insertOption(requestNo, "HELP",      helps);
mgr.insertOption(requestNo, "SITUATION", tags);

/* ★ 조건이 정해졌으니 추천을 계산한다.
     고친 경우에도 다시 돌린다. makeRecommend 는 옛 결과를 지우고 새로 넣는다. */
rec.makeRecommend(requestNo);

response.sendRedirect(request.getContextPath() + "/care/recommend.jsp?request_no=" + requestNo);
%>
