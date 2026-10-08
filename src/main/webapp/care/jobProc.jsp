<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.time.LocalDate" %>
<%@ page import="careshare.care.CaregiverBean" %>
<%@ page import="careshare.care.CaregiverMgr" %>
<%@ page import="careshare.care.JobMgr" %>
<%@ page import="careshare.care.JobPostBean" %>
<%@ page import="careshare.care.CareRequestBean" %>
<%@ page import="careshare.care.RecommendBean" %>
<%@ page import="careshare.care.RequestMgr" %>
<%@ page import="careshare.care.RequestRecommendMgr" %>
<%@ page import="careshare.common.AlarmBean" %>
<%@ page import="careshare.common.AlarmMgr" %>
<%@ page import="java.util.Vector" %>
<%@ page import="careshare.common.MemberMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 9 처리 · 구직 공고 등록·고치기·마감      담당 : 케어 ②
   기능 : CGV-06, CGV-07
   테이블 : job_post
   ── act = insert(등록) / update(고치기) / close(마감)
   ── 승인된 돌보미만 올릴 수 있고, 동시에 모집 중인 공고는 1개다.
   ── 고치기·마감은 번호와 함께 작성자도 본다 (Mgr 의 where 절).
   ── 올리면 조건이 맞는 모집 중 요청서의 보호자에게 알림을 만든다 (CGV-06, NTF-02).
   ── 올리기·고치기·마감 뒤에는 이 돌보미의 추천을 다시 계산한다 (JobMgr.recalcRecommend).
      추천 점수의 일정이 "공고가 있으면 공고 기준, 없으면 프로필 기준" 이기 때문이다 (기능 설계서 3.6).
   ── 마감 뒤 돌아갈 곳은 next 로 정한다 : mypage(돌보미 마이페이지 내 공고) / match(매칭 상세, link_no 필요).
      매칭이 확정되면 공고를 마감할지 고르게 하는 화면(CGV-07)이 쓴다.
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");
String base = request.getContextPath() + "/care/jobPost.jsp";

// 1. 로그인 · 회원 유형 · 승인 확인
String memberId = (String) session.getAttribute("idKey");
if (memberId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}
if (!"CAREGIVER".equals((String) session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/care/home.jsp");
	return;
}
String[] ap = new MemberMgr().getApprove(memberId, "CAREGIVER");
if (!"APPROVED".equals(ap[0])) {
	response.sendRedirect(request.getContextPath() + "/index.jsp?approve=" + ap[0]);
	return;
}

String act = request.getParameter("act");
JobMgr mgr = new JobMgr();

int postNo = 0;
try { postNo = Integer.parseInt(request.getParameter("post_no")); } catch (Exception e) {}

// 2. 마감 (CGV-07)
if ("close".equals(act)) {
	JobPostBean before = mgr.getPost(postNo);
	boolean wasOpen = before != null && memberId.equals(before.getMemberId()) && "OPEN".equals(before.getStatus());
	mgr.closePost(postNo, memberId);
	if (wasOpen) mgr.recalcRecommend(memberId);            // 공고가 없어졌으니 일정 점수는 프로필 기준으로 돌아간다
	String next = request.getParameter("next");
	String lno  = request.getParameter("link_no");
	if ("mypage".equals(next)) {
		response.sendRedirect(request.getContextPath() + "/care/caregiverMypage.jsp?tab=post&msg=pclose");
	} else if ("match".equals(next) && lno != null && lno.matches("[0-9]+")) {
		response.sendRedirect(request.getContextPath() + "/care/matchDetail.jsp?link_no=" + lno + "&msg=pclose");
	} else {
		response.sendRedirect(base + "?msg=close");
	}
	return;
}
if (!"insert".equals(act) && !"update".equals(act)) {
	response.sendRedirect(base);
	return;
}

// 3. 등록·고치기 공통 검사
boolean update = "update".equals(act);
if (update) {
	JobPostBean old = mgr.getPost(postNo);
	if (old == null || !memberId.equals(old.getMemberId()) || !"OPEN".equals(old.getStatus())) {
		response.sendRedirect(base);
		return;
	}
} else if (mgr.countOpen(memberId) > 0) {
	response.sendRedirect(base + "?err=open");            // 이미 게시 중인 공고가 있으면 새로 올릴 수 없다
	return;
}
String back = base + (update ? "?post_no=" + postNo + "&" : "?") + "err=";

// 형태 — 하루 / 정기 / 기타(직접 입력)
String careType = request.getParameter("care_type");
String careTypeEtc = request.getParameter("care_type_etc");
careTypeEtc = (careTypeEtc == null) ? "" : careTypeEtc.trim();
if (!"ONEDAY".equals(careType) && !"REGULAR".equals(careType) && !"ETC".equals(careType)) {
	response.sendRedirect(back + "type");
	return;
}
if ("ETC".equals(careType) && (careTypeEtc.length() == 0 || careTypeEtc.length() > 50)) {
	response.sendRedirect(back + "type");
	return;
}
if (!"ETC".equals(careType)) careTypeEtc = "";

// 기간 — 종료일이 시작일보다 이르면 안 되고, 이미 지난 날짜는 올릴 수 없다. 하루면 종료일 = 시작일
String startDate = request.getParameter("start_date");
String endDate   = request.getParameter("end_date");
try {
	LocalDate sd = LocalDate.parse(startDate);
	LocalDate ed = "ONEDAY".equals(careType) ? sd : LocalDate.parse(endDate);
	if (ed.isBefore(sd) || ed.isBefore(LocalDate.now())) throw new Exception();
	startDate = sd.toString();
	endDate   = ed.toString();
} catch (Exception e) {
	response.sendRedirect(back + "date");
	return;
}

// 요일 비트열 — 월화수목금토일 순서 7자리
char[] bits = {'0', '0', '0', '0', '0', '0', '0'};
String[] days = request.getParameterValues("day");
if (days != null) {
	for (int i = 0; i < days.length; i++) {
		try {
			int d = Integer.parseInt(days[i]);
			if (d >= 0 && d <= 6) bits[d] = '1';
		} catch (Exception e) {}
	}
}
String dayBit = new String(bits);
if ("ONEDAY".equals(careType)) {
	// 하루 공고는 요일을 받지 않는다. 시작일의 요일 하나만 켠다 (요청서의 하루 돌봄과 같다)
	char[] one = {'0', '0', '0', '0', '0', '0', '0'};
	one[LocalDate.parse(startDate).getDayOfWeek().getValue() - 1] = '1';      // 월=0 … 일=6
	dayBit = new String(one);
} else if ("0000000".equals(dayBit)) {
	response.sendRedirect(back + "day");
	return;
}

// 시각 — 30분 단위. 끝이 시작보다 이르면 자정을 넘는 것이므로 같을 때만 막는다.
// 같으면 24시간 근무가 되므로 받지 않는다 (최대 23시간 30분)
String startTime = request.getParameter("start_time");
String endTime   = request.getParameter("end_time");
String tp = "([01][0-9]|2[0-3]):(00|30):00";
if (startTime == null || endTime == null || !startTime.matches(tp) || !endTime.matches(tp) || startTime.equals(endTime)) {
	response.sendRedirect(back + "time");
	return;
}

// 금액 — 0 ~ 1,000,000원, 10원 단위. 안 적었다면 협의 가능이어야 한다
int pay = 0;
try {
	String payStr = request.getParameter("pay");
	if (payStr != null && !"".equals(payStr.trim())) pay = Integer.parseInt(payStr.trim());
} catch (Exception e) {
	response.sendRedirect(back + "pay");
	return;
}
String payNego = "Y".equals(request.getParameter("pay_nego")) ? "Y" : "N";
if (pay < 0 || pay > 1000000 || pay % 10 != 0 || (pay == 0 && !"Y".equals(payNego))) {
	response.sendRedirect(back + "pay");
	return;
}

String intro = request.getParameter("intro");
intro = (intro == null) ? "" : intro.trim();
if (intro.length() > 2000) intro = intro.substring(0, 2000);

// 4. 저장 — 대상·업무·지역·경험 태그는 프로필 값을 쓰므로 여기서 받지 않는다
JobPostBean bean = new JobPostBean();
bean.setPostNo(postNo);
bean.setMemberId(memberId);
bean.setStartDate(startDate);
bean.setEndDate(endDate);
bean.setDayBit(dayBit);
bean.setStartTime(startTime);
bean.setEndTime(endTime);
bean.setCareType(careType);
bean.setCareTypeEtc(careTypeEtc);
bean.setPay(pay);
bean.setPayNego(payNego);
bean.setIntro(intro);

if (update) {
	mgr.updatePost(bean);
	mgr.recalcRecommend(memberId);                         // 공고의 요일·시각·기간이 바뀌었으니 추천을 다시 계산한다
	response.sendRedirect(base + "?msg=edit");
} else {
	int inserted = mgr.insertPost(bean);          // 1 올렸다 / 0 이미 모집 중인 공고가 있다 / -1 저장하지 못했다
	// Mgr 는 실패해도 예외를 밖으로 던지지 않으므로 정말 올라갔는지 본다
	if (inserted == 0) {
		response.sendRedirect(base + "?err=open");      // 올리기를 빠르게 두 번 눌러 먼저 들어간 공고가 있다 — 알림·재계산을 또 하지 않는다
	} else if (inserted < 0 || mgr.countOpen(memberId) == 0) {
		response.sendRedirect(back + "save");
	} else {
		// 새 공고의 일정으로 추천을 다시 계산한다. 알림을 받은 보호자가 들어왔을 때 이미 새 점수가 보이게 알림보다 먼저 한다
		mgr.recalcRecommend(memberId);

		// 조건이 맞는 모집 중 요청서(제안 받기 켜짐)의 보호자에게 알린다
		Vector<RecommendBean> recs = new RequestRecommendMgr().listForCaregiver(memberId, 20);
		RequestMgr rMgr = new RequestMgr();
		AlarmMgr aMgr = new AlarmMgr();
		for (int i = 0; i < recs.size(); i++) {
			CareRequestBean q = rMgr.getRequest(recs.get(i).getRequestNo());
			if (q == null) continue;
			AlarmBean a = new AlarmBean();
			a.setMemberId(q.getMemberId());
			a.setAlarmKind("MATCH");
			a.setContent("내 요청서에 조건이 맞는 구직 공고가 올라왔습니다.");
			a.setLinkUrl("/care/caregiverProfile.jsp?id=" + memberId + "&request_no=" + q.getRequestNo());
			aMgr.insertAlarm(a);
		}
		response.sendRedirect(base + "?msg=ok");
	}
}
%>
