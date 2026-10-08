<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="java.net.URLEncoder" %>
<%@ page import="java.time.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%!
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
	}
	/* "2026-09-30 10:20:00" → "2시간 전" */
	static String ago(String reg) {
		try {
			LocalDateTime t = LocalDateTime.parse(reg.substring(0, 19).replace(' ', 'T'));
			long min = Duration.between(t, LocalDateTime.now()).toMinutes();
			if (min < 1)    return "방금";
			if (min < 60)   return min + "분 전";
			if (min < 1440) return (min / 60) + "시간 전";
			long day = min / 1440;
			return day == 1 ? "어제" : day + "일 전";
		} catch (Exception e) { return ""; }
	}
	/* 하루에 몇 시간인지. 끝이 시작보다 이르면 자정을 넘는 것 */
	static double hours(String st, String et) {
		try {
			int s = Integer.parseInt(st.substring(0, 2)) * 60 + Integer.parseInt(st.substring(3, 5));
			int e = Integer.parseInt(et.substring(0, 2)) * 60 + Integer.parseInt(et.substring(3, 5));
			if (e <= s) e += 1440;
			return (e - s) / 60.0;
		} catch (Exception e) { return 0; }
	}
%>
<%
/* 화면 9-2 · 열린 요청서 찾기   담당 : 케어 ②
   기능 : CGV-04, CGV-08, MAT-07 / 테이블 : care_request, request_option, tag
   ── 로그인한 보호자·돌보미(승인 상태 무관)·관리자가 볼 수 있다. 비회원은 로그인으로, 기관은 홈으로 보낸다.
      제안하기는 승인된 돌보미만 가능하다. 그 밖의 사람이 누르면 팝업으로 안내하고, 쉬는 중인 돌보미는 팝업에서 바로 활동 중으로 바꿀 수 있다.
   ── 보호자의 실명과 상세 주소는 나오지 않는다(구·동 단위까지만).
   ── 모집 중이면서 제안 받기(offer_yn)가 켜진 요청서만 나온다. 내가 쓴 요청서는 빠진다. */
request.setAttribute("menu",  "care");
request.setAttribute("title", "열린 요청서");

String myId = (String) session.getAttribute("idKey");
if (myId == null) {
	/* 로그인한 뒤 이 화면으로 돌아오게 한다 (MEM-04). tag 는 코드 모양일 때만 붙인다 */
	String back = "/care/requestList.jsp";
	String btag = request.getParameter("tag");
	if (btag != null && btag.matches("[A-Za-z0-9_]+")) back += "?tag=" + btag;
	response.sendRedirect(request.getContextPath()
	    + "/member/login.jsp?url=" + java.net.URLEncoder.encode(back, "UTF-8"));
	return;
}
String myType = (String) session.getAttribute("typeKey");
if (!"USER".equals(myType) && !"CAREGIVER".equals(myType) && !"ADMIN".equals(myType)) {    // 기관은 볼 수 없다
	response.sendRedirect(request.getContextPath() + "/care/home.jsp");
	return;
}

/* 제안하기를 누를 수 있는 사람 : ok(승인된 돌보미, 활동 중) / rest(승인됐지만 쉬는 중) / no(그 밖) */
CaregiverMgr cMgr = new CaregiverMgr();
CaregiverBean me = "CAREGIVER".equals(myType) ? cMgr.getCaregiver(myId) : null;
String offerMode = "no";
if (me != null && "APPROVED".equals(me.getApproveStatus())) offerMode = "Y".equals(me.getActiveYn()) ? "ok" : "rest";

String region  = request.getParameter("region");
String target  = request.getParameter("target");
String reqType = request.getParameter("req_type");
String fit     = (me == null) ? null : request.getParameter("fit");        // 내 조건은 돌보미에게만 있다
String tag     = request.getParameter("tag");
String sort    = request.getParameter("sort");
/* 정렬 : new(최신 순, 처음 들어오면 이것) / match(나에게 맞는 순) / pay */
if (!"pay".equals(sort) && !"match".equals(sort)) sort = "new";

int nowPage = 1;
try { nowPage = Integer.parseInt(request.getParameter("nowPage")); } catch (Exception e) {}
final int PER = 10;

/* "내 조건과 맞는 것만" — 내 활동 지역·돌볼 수 있는 대상·가능 요일이 겹치는 요청서만 */
String fitId  = "Y".equals(fit) ? myId : null;
String fitDay = (me == null) ? null : me.getDayBit();

RequestMgr mgr = new RequestMgr();
int total;
Vector<CareRequestBean> list = new Vector<CareRequestBean>();
Map<Integer, RecommendBean> recMap = new HashMap<Integer, RecommendBean>();    // 나에게 맞는 순일 때 요청서별 점수·이유

if ("match".equals(sort)) {
	/* CGV-04 — 구직 공고(없으면 프로필) 조건과 맞는 요청서를 점수 순으로. 위쪽 조건(지역·대상·형태·태그)도 함께 건다 */
	Vector<RecommendBean> recs = new RequestRecommendMgr().listForCaregiver(myId, 200);
	Vector<CareRequestBean> all = new Vector<CareRequestBean>();
	for (RecommendBean rb : recs) {
		CareRequestBean q = mgr.getRequest(rb.getRequestNo());
		if (q == null) continue;
		if (region  != null && !"".equals(region)  && !region.equals(q.getGu())) continue;
		if (target  != null && !"".equals(target)  && !target.equals(q.getTargetType())) continue;
		if (reqType != null && !"".equals(reqType) && !reqType.equals(q.getCareType())) continue;
		if (tag != null && !"".equals(tag) && !mgr.getOption(q.getRequestNo(), "SITUATION").contains(tag)) continue;
		all.add(q);
		recMap.put(Integer.valueOf(q.getRequestNo()), rb);
	}
	total = all.size();
	int from0 = Math.min((Math.max(nowPage, 1) - 1) * PER, total);
	for (int i = from0; i < total && i < from0 + PER; i++) list.add(all.get(i));
} else {
	total = mgr.countOpenSearch(region, target, reqType, tag, fitId, fitDay, myId);
}
int totalPage = Math.max(1, (total + PER - 1) / PER);
if (nowPage < 1) nowPage = 1;
if (nowPage > totalPage) nowPage = totalPage;
if (!"match".equals(sort)) {
	list = mgr.listOpenSearch(region, target, reqType, tag, fitId, fitDay, sort, myId, (nowPage - 1) * PER, PER);
}

/* 상황 태그 이름 사전 — 요청서에는 코드만 저장돼 있다 */
Vector<TagBean> sitTags = new TagMgr().listTag("SITUATION");
Map<String, String> tagName = new HashMap<String, String>();
for (TagBean t : sitTags) tagName.put(t.getTagCode(), t.getTagName());

StringBuilder qb = new StringBuilder();
if (region  != null && !"".equals(region))  qb.append("&region=").append(URLEncoder.encode(region, "UTF-8"));
if (target  != null && !"".equals(target))  qb.append("&target=").append(URLEncoder.encode(target, "UTF-8"));
if (reqType != null && !"".equals(reqType)) qb.append("&req_type=").append(URLEncoder.encode(reqType, "UTF-8"));
if ("Y".equals(fit)) qb.append("&fit=Y");
String cond = qb.toString();                                    // 태그·정렬·쪽을 뺀 나머지 조건
String tagQ = (tag == null || "".equals(tag)) ? "" : "&tag=" + URLEncoder.encode(tag, "UTF-8");

String[] regionOpt = { "해운대구","수영구","남구","동래구","연제구","부산진구","금정구","북구",
                       "사상구","사하구","강서구","서구","중구","동구","영도구","기장군" };
String[] dayName = { "월","화","수","목","금","토","일" };
RecommendMgr recMgr = new RecommendMgr();
%>
<% PageText pageTxt = new PageText("care/requestlist", "ADMIN".equals(session.getAttribute("typeKey"))); %>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:30px 0 80px}
.fbar{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:18px 22px;
  margin-bottom:18px;display:flex;gap:12px;align-items:flex-end;flex-wrap:wrap;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.fbar .field{margin:0;flex:1;min-width:150px}
.fbar .field label{font-size:12px;color:var(--sub);margin-bottom:6px;display:block}
.fbar .btn{flex:none;height:46px}
.tagbar{display:flex;flex-wrap:wrap;gap:8px;margin-bottom:18px}
.tagbar a{border:1px solid #dce9e5;background:#fff;border-radius:var(--r-pill);padding:8px 15px;
  font-size:13px;color:#5b6b68;text-decoration:none}
.tagbar a.on{background:var(--mint-soft);border-color:var(--mint);color:var(--mint-dark);font-weight:700}
.ch{display:flex;align-items:center;margin-bottom:14px}
.ch .cnt{font-size:14px;color:var(--sub)}
.ch .cnt b{color:var(--text);font-weight:800}
.ch .tabs{margin-left:auto;margin-bottom:0}
.rq{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 24px;margin-bottom:12px;
  display:flex;gap:20px;align-items:flex-start;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.rq:hover{border-color:#c7e2dc}
.rq .main{flex:1;min-width:0}
.rq h4{margin:0 0 7px;font-size:16px;display:flex;align-items:center;gap:8px}
.rq .m{font-size:13px;color:var(--sub);margin-bottom:11px;line-height:1.7}
.rq .m b{color:#44544f}
.rq .tg{display:flex;flex-wrap:wrap;gap:6px}
.rq .tg span{background:#f0f4f3;color:#6d7c79;border-radius:var(--r-pill);padding:5px 11px;font-size:12px}
.rq .tg span.sit{background:var(--mint-soft);color:var(--mint-dark);font-weight:700}
.rq .side{width:132px;flex:none;text-align:right;border-left:1px solid #eef3f1;padding-left:20px}
.rq .side .pay{font-size:18px;font-weight:800;color:var(--mint-dark);letter-spacing:-.03em}
.rq .side .pay small{font-size:12px;color:#9ba7a4;font-weight:400;display:block;margin-top:2px}
.rq .side .btn{width:100%;margin-top:14px}
.rq .side .ago{font-size:12px;color:#9ba7a4;margin-top:9px}
.modal-dim{position:fixed;top:0;left:0;width:100%;height:100%;background:rgba(0,0,0,0.5);display:none;place-items:center;z-index:999}
.modal-box{background:#fff;border-radius:var(--r-md);width:400px;padding:26px 26px 22px;box-shadow:0 10px 25px rgba(0,0,0,0.15)}
.modal-box p{margin:0 0 20px;font-size:15px;color:var(--text);line-height:1.6}
.modal-box .yn{display:flex;justify-content:flex-end;gap:8px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <b>열린 요청서</b></div>
    <h1><%= pageTxt.text("care.requestlist.head.title") %></h1>
    <p><%= pageTxt.text("care.requestlist.head.desc") %></p>
  </div>
</section>

<main>
  <form class="fbar" method="get">
    <input type="hidden" name="sort" value="<%=sort%>">
<% if (tag != null && !"".equals(tag)) { %><input type="hidden" name="tag" value="<%=h(tag)%>"><% } %>
    <div class="field">
      <label>지역</label>
      <select name="region">
        <option value="">부산 전체</option>
<% for (String r : regionOpt) { %>
        <option <%= r.equals(region) ? "selected" : "" %>><%=r%></option>
<% } %>
      </select>
    </div>
    <div class="field">
      <label>대상</label>
      <select name="target">
        <option value="">모두</option>
        <option value="SENIOR"   <%= "SENIOR".equals(target) ? "selected" : "" %>>어르신</option>
        <option value="DISABLED" <%= "DISABLED".equals(target) ? "selected" : "" %>>장애가 있는 가족</option>
        <option value="INFANT"   <%= "INFANT".equals(target) ? "selected" : "" %>>아이</option>
      </select>
    </div>
    <div class="field">
      <label>형태</label>
      <select name="req_type">
        <option value="">모두</option>
        <option value="REGULAR" <%= "REGULAR".equals(reqType) ? "selected" : "" %>>정기</option>
        <option value="ONEDAY"  <%= "ONEDAY".equals(reqType) ? "selected" : "" %>>하루</option>
        <option value="ETC"     <%= "ETC".equals(reqType) ? "selected" : "" %>>기타</option>
      </select>
    </div>
<% if (me != null) { %>
    <div class="field">
      <label>내 조건과 맞는 것만</label>
      <select name="fit">
        <option value="">모두 보기</option>
        <option value="Y" <%= "Y".equals(fit) ? "selected" : "" %>>내 지역·대상·요일과 겹치는 것만</option>
      </select>
    </div>
<% } %>
    <button type="submit" class="btn btn-primary">찾기</button>
  </form>

  <div class="tagbar">
    <a class="<%= (tag == null || "".equals(tag)) ? "on" : "" %>" href="?sort=<%=sort%><%=cond%>">전체</a>
<% for (TagBean t : sitTags) { %>
    <a class="<%= t.getTagCode().equals(tag) ? "on" : "" %>" href="?sort=<%=sort%><%=cond%>&tag=<%=URLEncoder.encode(t.getTagCode(), "UTF-8")%>"><%=h(t.getTagName())%></a>
<% } %>
  </div>

  <div class="ch">
    <span class="cnt"><%= pageTxt.text("care.requestlist.count", total) %></span>
    <div class="tabs">
      <a class="<%= "match".equals(sort) ? "on" : "" %>" href="?sort=match<%=cond%><%=tagQ%>">나에게 맞는 순</a>
      <a class="<%= "new".equals(sort) ? "on" : "" %>"  href="?sort=new<%=cond%><%=tagQ%>">최신 순</a>
      <a class="<%= "pay".equals(sort) ? "on" : "" %>"  href="?sort=pay<%=cond%><%=tagQ%>">금액 높은 순</a>
    </div>
  </div>

<% if (list.size() == 0) { %>
  <div class="empty">
    <p><%= pageTxt.text("care.requestlist.empty.title") %></p>
    <span><%= pageTxt.text("care.requestlist.empty.desc") %></span>
  </div>
<% } %>
<%
for (CareRequestBean r : list) {
  String tname = "SENIOR".equals(r.getTargetType()) ? "어르신" : "DISABLED".equals(r.getTargetType()) ? "장애가 있는 가족"
               : "INFANT".equals(r.getTargetType()) ? "아이" : (r.getTargetEtc() != null && !"".equals(r.getTargetEtc()) ? r.getTargetEtc() : "기타");
  String ctype = "ONEDAY".equals(r.getCareType()) ? "하루" : "REGULAR".equals(r.getCareType()) ? "정기"
               : (r.getCareTypeEtc() != null && !"".equals(r.getCareTypeEtc()) ? r.getCareTypeEtc() : "기타");
  StringBuilder dsb = new StringBuilder();
  String db = r.getDayBit();
  if (db != null && db.length() == 7) {
    for (int d = 0; d < 7; d++) if (db.charAt(d) == '1') { if (dsb.length() > 0) dsb.append(" · "); dsb.append(dayName[d]); }
  }
  String st = r.getStartTime() == null ? "" : r.getStartTime().substring(0, 5);
  String et = r.getEndTime()   == null ? "" : r.getEndTime().substring(0, 5);
  double hr = hours(r.getStartTime(), r.getEndTime());
  boolean night = (st.compareTo(et) >= 0);
  int linkCnt = recMgr.countLink(r.getRequestNo());
  Vector<String> helps = mgr.getOption(r.getRequestNo(), "HELP");
  Vector<String> sits  = mgr.getOption(r.getRequestNo(), "SITUATION");
%>
  <div class="rq">
    <div class="main">
      <h4><%=h(tname)%> <%=h(ctype)%> 돌봄
        <% if (linkCnt > 0) { %><span class="badge b-yellow">문의 <%=linkCnt%></span><% } else { %><span class="badge b-mint">모집 중</span><% } %></h4>
      <div class="m">
        <%=h(tname)%><%= (r.getAgeRange() != null && !"".equals(r.getAgeRange())) ? " (" + h(r.getAgeRange()) + ")" : "" %> ·
        <b><%=h(r.getGu())%><%= (r.getDong() != null && !"".equals(r.getDong())) ? " " + h(r.getDong()) : "" %></b><br>
        <%= dsb.length() == 0 ? "요일 협의" : dsb.toString() %> &nbsp; <b><%=st%> ~ <%=et%></b> &nbsp;|&nbsp;
        <%=r.getStartDate()%> 부터 <%=h(ctype)%> &nbsp;|&nbsp; 하루 <%= hr == Math.floor(hr) ? String.valueOf((int) hr) : String.valueOf(hr) %>시간<%= night ? " (야간)" : "" %>
      </div>
      <div class="tg">
<% for (String code : sits) { if (tagName.get(code) != null) { %><span class="sit"><%=h(tagName.get(code))%></span><% } } %>
<% for (String hp : helps) { %><span><%=h(hp)%></span><% } %>
      </div>
<%   RecommendBean rcm = recMap.get(Integer.valueOf(r.getRequestNo()));
     if (rcm != null) { %>
      <div class="m" style="margin:11px 0 0"><span class="badge b-mint">추천 <%=rcm.getScore()%>점</span> &nbsp;<%=h(rcm.getReason())%></div>
<%   } %>
    </div>
    <div class="side">
      <div class="pay"><% if (r.getPay() > 0) { %><%= String.format("%,d", r.getPay()) %>원<small>시간당<%= "Y".equals(r.getPayNego()) ? " · 협의 가능" : "" %></small><% } else { %>협의<small>금액을 적지 않음</small><% } %></div>
      <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/offer.jsp?request_no=<%=r.getRequestNo()%>"<%= "ok".equals(offerMode) ? "" : " onclick=\"return offerBlock('" + offerMode + "')\"" %>>제안하기</a>
      <form method="post" action="<%=request.getContextPath()%>/care/chatStart.jsp" style="margin:6px 0 0">
        <input type="hidden" name="mode" value="cgv">
        <input type="hidden" name="request_no" value="<%=r.getRequestNo()%>">
        <button type="submit" class="btn btn-ghost btn-sm"<%= "ok".equals(offerMode) ? "" : " onclick=\"return offerBlock('" + offerMode + "')\"" %>>문의하기</button>
      </form>
      <div class="ago"><%=ago(r.getRegDate())%></div>
    </div>
  </div>
<% } %>

<% if (list.size() > 0) { %>
  <div class="pager">
<%   /* 페이지 번호는 1~10, 11~20 처럼 10개씩 묶어서 보여 준다. 이전·다음은 묶음 단위로 옮기고, 맨처음·맨끝은 첫·끝 페이지로 간다
        (돌보미 찾기 caregiverList.jsp 와 같은 방식) */
     int from = ((nowPage - 1) / 10) * 10 + 1, to = Math.min(totalPage, from + 9);
     String pg = "?sort=" + sort + cond + tagQ + "&nowPage=";
     if (nowPage > 1) { %><a href="<%=pg%>1">맨처음</a><% }
     if (from > 1) { %><a href="<%=pg%><%=from - 1%>">이전</a><% }
     for (int p = from; p <= to; p++) { %><a class="<%= p == nowPage ? "on" : "" %>" href="<%=pg%><%=p%>"><%=p%></a><% }
     if (to < totalPage) { %><a href="<%=pg%><%=to + 1%>">다음</a><% }
     if (nowPage < totalPage) { %><a href="<%=pg%><%=totalPage%>">맨끝</a><% } %>
  </div>
<% } %>
</main>

<%-- 제안하기를 막는 팝업 : no 는 확인만, rest 는 예 / 아니오 (예 → 활동 중으로 바꾸고 이 목록으로 돌아온다) --%>
<div class="modal-dim" id="offerModal">
  <div class="modal-box">
    <p id="offerText"></p>
    <div class="yn">
      <button type="button" class="btn btn-ghost" id="offerNo" onclick="closeOffer()">아니오</button>
      <button type="button" class="btn btn-primary" id="offerYes" onclick="doOffer()">예</button>
    </div>
  </div>
</div>
<form id="restForm" method="post" action="<%=request.getContextPath()%>/care/statusProc.jsp" style="display:none">
  <input type="hidden" name="st" value="ACTIVE">
  <input type="hidden" name="url" value="<%=h("/care/requestList.jsp" + (request.getQueryString() == null ? "" : "?" + request.getQueryString()))%>">
</form>
<script>
var offerKind = '';
function offerBlock(kind) {
  offerKind = kind;
  var rest = (kind === 'rest');
  document.getElementById('offerText').textContent = rest
    ? '쉬어가기 상태입니다. 활동 중으로 바꾸시겠습니까?'
    : '승인된 돌보미만 제안하거나 문의할 수 있습니다.';
  document.getElementById('offerNo').style.display = rest ? '' : 'none';
  document.getElementById('offerYes').textContent = rest ? '예' : '확인';
  document.getElementById('offerModal').style.display = 'grid';
  return false;
}
function closeOffer() { document.getElementById('offerModal').style.display = 'none'; }
function doOffer() {
  if (offerKind === 'rest') document.getElementById('restForm').submit();
  else closeOffer();
}
</script>

<script>
/* 문의하기가 막혔을 때 chatStart.jsp 가 inq=이유 로 돌려보낸다 */
(function () {
  var q = new URLSearchParams(location.search).get('inq');
  var m = { 1: '문의를 받을 수 없는 요청서입니다.', 3: '문의를 시작하지 못했습니다. 잠시 뒤 다시 시도해 주세요.', 4: '승인되고 활동 중인 돌보미만 문의할 수 있습니다.', 5: '이 요청서는 지금 대화가 가득 차 더 문의할 수 없습니다.' };
  if (q && m[q]) window.addEventListener('DOMContentLoaded', function () { toast(m[q], true); });
})();
</script>

<%@ include file="/inc/bottom.jsp" %>
