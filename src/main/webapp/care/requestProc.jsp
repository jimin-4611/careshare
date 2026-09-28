<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   요청서 작성·수정 처리      담당 : 케어 ① (팀장)
   기능 : REQ-01 ~ REQ-05, MAT-01 / 테이블 : care_request, request_option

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
bean.setOfferYn(request.getParameter("offer_yn") != null ? "Y" : "N");

/* 여러 개를 고르는 값은 화면에서 쉼표로 묶어 hidden 에 담아 보낸다 */
String helpList = request.getParameter("help_list");
String tagList  = request.getParameter("tag_list");
String[] helps = (helpList == null || "".equals(helpList)) ? null : helpList.split(",");
String[] tags  = (tagList  == null || "".equals(tagList))  ? null : tagList.split(",");

int requestNo = 0;

if (isEdit) {

	requestNo = Integer.parseInt(no);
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
