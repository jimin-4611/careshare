<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="java.net.URLEncoder" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%!
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
	}
	static String dayText(String bit) {
		String[] nm = { "월","화","수","목","금","토","일" };
		StringBuilder sb = new StringBuilder();
		if (bit != null && bit.length() == 7) {
			for (int d = 0; d < 7; d++) if (bit.charAt(d) == '1') { if (sb.length() > 0) sb.append(" · "); sb.append(nm[d]); }
		}
		return sb.length() == 0 ? "요일 협의" : sb.toString();
	}
	static String hm(String t) { return (t == null || t.length() < 5) ? "" : t.substring(0, 5); }
	static String day10(String t) { return (t == null || t.length() < 10) ? "" : t.substring(0, 10); }
%>
<%
/* 화면 9-1 · 돌보미 마이페이지   담당 : 케어 ②
   기능 : CGV-03, CGV-05, MYP-10 / 테이블 : caregiver, job_post, care_link, care_request
   ── 보호자용 마이페이지(화면 22)와 쓰는 테이블이 달라서 화면을 나눴다.
   ── 상대 보호자의 이름은 매칭이 확정되기 전에는 성만 보인다. */
request.setAttribute("menu",  "mypage");
request.setAttribute("title", "돌보미 마이페이지");

String myId = (String) session.getAttribute("idKey");
if (myId == null) {
	/* 로그인한 뒤 이 화면으로 돌아오게 한다 (MEM-04). tab 은 정해진 값일 때만 붙인다 */
	String back = "/care/caregiverMypage.jsp";
	String btab = request.getParameter("tab");
	if (btab != null && btab.matches("link|wait|done|post|review")) back += "?tab=" + btab;
	response.sendRedirect(request.getContextPath()
	    + "/member/login.jsp?url=" + java.net.URLEncoder.encode(back, "UTF-8"));
	return;
}
if (!"CAREGIVER".equals((String) session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp");
	return;
}

CaregiverMgr mgr = new CaregiverMgr();
CaregiverBean me = mgr.getCaregiver(myId);
if (me == null) {                                   // 아직 돌보미 등록을 마치지 않았다
	response.sendRedirect(request.getContextPath() + "/member/caregiverJoin.jsp");
	return;
}
MemberBean mem = mgr.getMember(myId);
String appr = me.getApproveStatus();
boolean approved = "APPROVED".equals(appr);

String tab = request.getParameter("tab");
if (!"wait".equals(tab) && !"done".equals(tab) && !"post".equals(tab) && !"review".equals(tab)) tab = "link";
String msg = request.getParameter("msg");

int nowPage = 1;
try { nowPage = Integer.parseInt(request.getParameter("nowPage")); } catch (Exception e) {}
final int PER = 8;

/* 탭별 개수 — 완료·취소 건수까지 함께 보여 준다 */
int cntLink = mgr.countLink(myId, "link");
int cntWait = mgr.countLink(myId, "wait");
int cntDone = mgr.countLink(myId, "done");

Vector<CareLinkBean> links = new Vector<CareLinkBean>();
Vector<JobPostBean> posts = new Vector<JobPostBean>();
Vector<CareRequestBean> reviews = new Vector<CareRequestBean>();
int total = 0;
if ("post".equals(tab)) {
	posts = new JobMgr().listByCaregiver(myId);
} else if ("review".equals(tab)) {
	reviews = mgr.listReview(myId);
} else {
	total = "wait".equals(tab) ? cntWait : "done".equals(tab) ? cntDone : cntLink;
}
int totalPage = Math.max(1, (total + PER - 1) / PER);
if (nowPage < 1) nowPage = 1;
if (nowPage > totalPage) nowPage = totalPage;
if (!"post".equals(tab) && !"review".equals(tab)) links = mgr.listLink(myId, tab, (nowPage - 1) * PER, PER);

Vector<CaregiverOptionBean> rgList = mgr.listOption(myId, "REGION");
int expKinds = mgr.listOption(myId, "EXP").size();
String photo = mgr.getPhotoSrc(request.getContextPath(), myId);
String nm = (mem == null || mem.getName() == null || mem.getName().length() == 0) ? "돌보미" : mem.getName();
String regionTx = "";
for (int i = 0; i < rgList.size(); i++) regionTx += (i > 0 ? ", " : "") + rgList.get(i).getCodeValue();
%>
<% PageText pageTxt = new PageText("care/caregivermypage", "ADMIN".equals(session.getAttribute("typeKey"))); %>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:30px 0 80px;display:flex;gap:24px;align-items:flex-start}
.side{width:280px;flex:none;position:sticky;top:98px}
.body{flex:1;min-width:0}
.me{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:24px;text-align:center;
  margin-bottom:16px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.me .av{width:74px;height:74px;border-radius:22px;margin:0 auto 13px;background:#dcf2ed;color:#237f72;overflow:hidden;
  display:grid;place-items:center;font-size:25px;font-weight:800}
.me .av img{width:100%;height:100%;object-fit:cover}
.me h3{margin:0 0 5px;font-size:17px}
.me .sub2{font-size:13px;color:var(--sub);margin-bottom:16px}
.me .sw{display:flex;align-items:center;justify-content:center;gap:9px;background:var(--bg);
  border-radius:var(--r-sm);padding:11px;font-size:13px}
.me .sw b{color:var(--mint-dark)}
.me .btn{width:100%;margin-top:12px}
.me form{margin:0}
.stat{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 22px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.stat h3{margin:0 0 14px;font-size:15px}
.stat .s{display:flex;justify-content:space-between;font-size:14px;padding:8px 0;
  border-bottom:1px solid #f4f7f6}
.stat .s:last-child{border-bottom:0}
.stat .s span{color:var(--sub)}
.stat .s b{font-weight:800}
.stat .s b.star{color:#c99a1f}
.lk{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 24px;margin-bottom:12px;
  display:flex;gap:18px;align-items:center;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.lk .t{flex:1;min-width:0}
.lk .t b{font-size:15px;display:block;margin-bottom:5px}
.lk .t small{font-size:13px;color:var(--sub);line-height:1.7;display:block}
.lk .a{flex:none;display:flex;gap:8px;align-items:center}
.lk form{margin:0}
.lk .unread{background:var(--danger);color:#fff;border-radius:var(--r-pill);font-size:11px;font-weight:700;padding:1px 7px;margin-left:5px}
.rv{border-top:1px solid #eef3f1;padding:15px 0}
.rv:first-child{border-top:0;padding-top:0}
.rv .rh{display:flex;align-items:center;gap:9px;margin-bottom:6px}
.rv .rh .star{color:#c99a1f;font-size:13px;font-weight:700}
.rv .rh span:last-child{margin-left:auto;font-size:12px;color:#9ba7a4}
.rv p{margin:0;font-size:14px;color:#44544f;line-height:1.7;white-space:pre-line}
.card-box{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 24px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
</style>

<section class="page-head">
  <div class="page-head-inner"><h1><%= pageTxt.text("care.caregivermypage.head.title") %></h1><p><%= pageTxt.text("care.caregivermypage.head.desc") %></p></div>
</section>

<main>
  <div class="side">
    <div class="me">
      <div class="av">
<% if (photo != null) { %><img src="<%=photo%>" alt="">
<% } else { %><%=h(nm.substring(0, 1))%><% } %>
      </div>
      <h3><%=h(nm)%></h3>
      <div class="sub2">돌보미<%= regionTx.length() > 0 ? " · " + h(regionTx) : "" %></div>
      <div class="sw">지금 상태 &nbsp;<b<%= approved && !"Y".equals(me.getActiveYn()) ? " style=\"color:var(--danger)\"" : "" %>><%= "PENDING".equals(appr) ? "승인 대기" : "REJECTED".equals(appr) ? "반려됨"
                                            : "Y".equals(me.getActiveYn()) ? "활동 중" : "쉬는 중" %></b></div>
<% if (approved) { %>
      <form method="post" action="<%=request.getContextPath()%>/care/statusProc.jsp">
        <input type="hidden" name="st" value="<%= "Y".equals(me.getActiveYn()) ? "REST" : "ACTIVE" %>">
        <button type="submit" class="btn btn-ghost btn-sm"><%= "Y".equals(me.getActiveYn()) ? "쉬어가기로 바꾸기" : "다시 활동하기" %></button>
      </form>
<% } %>
<% if (approved) { %>
      <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/caregiverProfile.jsp?id=<%=h(myId)%>">내 공개 프로필 보기</a>
<% } %>
      <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/member/caregiverJoin.jsp<%= "REJECTED".equals(appr) ? "" : "?mode=edit" %>"><%= "REJECTED".equals(appr) ? "내용 고쳐 다시 내기" : "프로필 고치기" %></a>
    </div>
    <div class="stat">
      <h3><%= pageTxt.text("care.caregivermypage.record.title") %></h3>
      <div class="s"><span>평균 평점</span><b class="star">★ <%= String.format("%.1f", me.getAvgRating()) %></b></div>
      <div class="s"><span>받은 후기</span><b><%=me.getReviewCount()%></b></div>
      <div class="s"><span>매칭 완료</span><b><%=me.getMatchDoneCount()%></b></div>
      <div class="s"><span>응답률</span><b><%=me.getResponseRate()%>%</b></div>
      <div class="s"><span>커뮤니티 답변 채택</span><b><%=me.getAnswerPickCount()%></b></div>
      <div class="s"><span>쌓인 상황 경험</span><b><%=expKinds%>종</b></div>
    </div>
  </div>

  <div class="body">
<% if ("PENDING".equals(appr)) { %>
<%   if ("certpending".equals(msg)) { %>
    <div class="notice-line">보유 자격이 바뀌어 관리자가 다시 확인합니다. 승인될 때까지 검색·추천·제안에서 빠집니다.</div>
<%   } %>
    <div class="notice-line"><%= pageTxt.text("care.caregivermypage.state.pending") %></div>
<% } else if ("REJECTED".equals(appr)) { %>
    <div class="notice-line" style="background:#fff;border:1px solid var(--danger);color:var(--danger)">
      <%= pageTxt.text("care.caregivermypage.state.rejected") %><%= (me.getRejectReason() == null || "".equals(me.getRejectReason())) ? "" : " 사유 : " + h(me.getRejectReason()) %> <%= pageTxt.text("care.caregivermypage.state.rejectfix") %>
    </div>
<% } else { %>
<%   if ("pclose".equals(msg)) { %>
    <div class="notice-line">공고를 마감했습니다.</div>
<%   } %>
<%   if ("Y".equals(me.getActiveYn())) { %>
    <div class="notice-line"><%= pageTxt.text("care.caregivermypage.state.active") %></div>
<%   } else { %>
    <div class="notice-line" style="color:var(--danger)"><%= pageTxt.text("care.caregivermypage.state.rest") %></div>
<%   } %>
<% } %>

<%
   /* CGV-07 : 진행 중인 매칭이 있는데 모집 중인 구직 공고가 남아 있으면 마감할지 묻는다. "계속 모집" 은 이번 접속에서 다시 묻지 않는다 */
   if ("1".equals(request.getParameter("keep"))) session.setAttribute("keepPost", "Y");
   if (cntLink > 0 && !"Y".equals((String) session.getAttribute("keepPost"))) {
       JobPostBean askPost = null;
       for (JobPostBean jp : new JobMgr().listByCaregiver(myId)) if ("OPEN".equals(jp.getStatus())) askPost = jp;
       if (askPost != null) {
%>
    <div class="notice-line" style="justify-content:space-between">
      <span><%= pageTxt.text("care.caregivermypage.askclose") %></span>
      <span style="display:flex;gap:8px;align-items:center">
        <form method="post" action="<%=request.getContextPath()%>/care/jobProc.jsp" style="margin:0">
          <input type="hidden" name="act" value="close">
          <input type="hidden" name="post_no" value="<%=askPost.getPostNo()%>">
          <input type="hidden" name="next" value="mypage">
          <button type="submit" class="btn btn-primary btn-sm">공고 마감</button>
        </form>
        <a class="btn btn-ghost btn-sm" href="?tab=<%=tab%>&keep=1">계속 모집</a>
      </span>
    </div>
<%     }
   } %>

    <div class="tabs" style="margin-bottom:16px">
      <a class="<%= "link".equals(tab)?"on":"" %>" href="?tab=link">진행 중 매칭<span class="n"><%=cntLink%></span></a>
      <a class="<%= "wait".equals(tab)?"on":"" %>" href="?tab=wait">문의·제안<span class="n"><%=cntWait%></span></a>
      <a class="<%= "done".equals(tab)?"on":"" %>" href="?tab=done">완료<span class="n"><%=cntDone%></span></a>
      <a class="<%= "post".equals(tab)?"on":"" %>" href="?tab=post">내 공고</a>
      <a class="<%= "review".equals(tab)?"on":"" %>" href="?tab=review">받은 후기<span class="n"><%=me.getReviewCount()%></span></a>
    </div>

<% if ("post".equals(tab)) { %>
    <div style="display:flex;justify-content:flex-end;margin-bottom:12px">
      <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/jobPost.jsp?from=my">구직 공고 올리기</a>
    </div>
<%   if (posts.size() == 0) { %>
    <div class="empty"><p><%= pageTxt.text("care.caregivermypage.post.empty.title") %></p><span><%= pageTxt.text("care.caregivermypage.post.empty.desc") %></span></div>
<%   }
     for (JobPostBean p : posts) {
       String ctype = "ONEDAY".equals(p.getCareType()) ? "하루" : "REGULAR".equals(p.getCareType()) ? "정기"
                    : (p.getCareTypeEtc() != null && !"".equals(p.getCareTypeEtc()) ? p.getCareTypeEtc() : "기타");
       boolean open = "OPEN".equals(p.getStatus()); %>
    <div class="lk">
      <span class="badge <%= open ? "b-mint" : "b-gray" %>"><%= open ? "모집 중" : "CLOSED".equals(p.getStatus()) ? "마감" : "기간 지남" %></span>
      <span class="t"><b><%=h(dayText(p.getDayBit()))%> &nbsp;<%=hm(p.getStartTime())%> ~ <%=hm(p.getEndTime())%></b>
        <small><%=h(ctype)%> &nbsp;|&nbsp; <%=p.getStartDate()%> ~ <%=p.getEndDate()%> &nbsp;|&nbsp;
        <%= p.getPay() > 0 ? "시간당 " + String.format("%,d", p.getPay()) + "원" : "금액 협의" %></small></span>
<%     if (open) { %>
      <span class="a">
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/jobPost.jsp?from=my&post_no=<%=p.getPostNo()%>">고치기</a>
        <form method="post" action="<%=request.getContextPath()%>/care/jobProc.jsp" onsubmit="return confirm('이 공고를 마감할까요?');">
          <input type="hidden" name="act" value="close">
          <input type="hidden" name="post_no" value="<%=p.getPostNo()%>">
          <button type="submit" class="btn btn-ghost btn-sm">마감</button>
        </form>
      </span>
<%     } %>
    </div>
<%   } %>

<% } else if ("review".equals(tab)) { %>
<%   if (reviews.size() == 0) { %>
    <div class="empty"><p><%= pageTxt.text("care.caregivermypage.review.empty.title") %></p><span><%= pageTxt.text("care.caregivermypage.review.empty.desc") %></span></div>
<%   } else { %>
    <div class="card-box">
<%     for (CareRequestBean r : reviews) {
         StringBuilder stars = new StringBuilder();
         for (int s = 1; s <= 5; s++) stars.append(s <= r.getRating() ? "★" : "☆");
         /* 작성자는 돌보미 프로필과 같게 보인다 — 보호자 이름의 첫 글자만, 탈퇴한 회원은 "탈퇴한 회원" (MEM-07).
            전에는 아이디 첫 글자를 보여 주었고 탈퇴 회원 처리가 없었다 */
         String w;
         if ("WITHDRAWN".equals(r.getWriterStatus())) {
           w = "탈퇴한 회원";
         } else {
           String wn = r.getWriterName();
           w = (wn == null || wn.length() == 0) ? "보호자" : "보호자 " + wn.substring(0, 1) + "○○";
         } %>
      <div class="rv">
        <div class="rh"><b><%=h(w)%></b><span class="star"><%=stars%></span><span><%=day10(r.getReviewDate())%></span></div>
        <p><%=h(r.getReview())%></p>
      </div>
<%     } %>
    </div>
<%   } %>

<% } else { %>
<%   if (links.size() == 0) { %>
    <div class="empty">
      <p><%= "link".equals(tab) ? pageTxt.text("care.caregivermypage.link.empty.title") : "wait".equals(tab) ? pageTxt.text("care.caregivermypage.wait.empty.title") : pageTxt.text("care.caregivermypage.done.empty.title") %></p>
      <span><%= "link".equals(tab) ? pageTxt.text("care.caregivermypage.link.empty.desc") : "wait".equals(tab) ? pageTxt.text("care.caregivermypage.wait.empty.desc") : pageTxt.text("care.caregivermypage.done.empty.desc") %></span>
      <% if ("wait".equals(tab) && approved) { %><br><br><a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/requestList.jsp">열린 요청서 보기</a><% } %>
    </div>
<%   }
     for (CareLinkBean l : links) {
       String tname = "SENIOR".equals(l.getTargetType()) ? "어르신" : "DISABLED".equals(l.getTargetType()) ? "장애가 있는 가족"
                    : "INFANT".equals(l.getTargetType()) ? "아이" : "돌봄";
       String badge, bcls;
       if ("wait".equals(tab)) {
         if ("OFFERED".equals(l.getStatus())) {
           badge = "CAREGIVER".equals(l.getStartedBy()) ? "제안함" : "요청 받음";  bcls = "b-yellow";
         } else { badge = "문의 중"; bcls = "b-gray"; }
       } else if ("done".equals(tab)) {
         badge = "CANCELED".equals(l.getRequestStatus()) ? "취소" : "완료";  bcls = "b-gray";
       } else { badge = "진행 중"; bcls = "b-mint"; }
       String period = (l.getOfferStart() != null && !"".equals(l.getOfferStart()))
                     ? day10(l.getOfferStart()) + (l.getOfferEnd() != null && !"".equals(l.getOfferEnd()) ? " ~ " + day10(l.getOfferEnd()) : " 부터") : ""; %>
    <div class="lk">
      <span class="badge <%=bcls%>"><%=badge%></span>
      <span class="t"><b><%=h(l.getCaregiverName())%> 보호자 · <%=tname%> 돌봄</b>
        <small><%=h(dayText(l.getDayBit()))%> &nbsp;<%=hm(l.getStartTime())%> ~ <%=hm(l.getEndTime())%>
          <%= period.length() > 0 ? "&nbsp;|&nbsp; " + period : "" %>
          <%= l.getOfferPay() > 0 ? "&nbsp;|&nbsp; 시간당 " + String.format("%,d", l.getOfferPay()) + "원" : "" %><br>
          <%=h(l.getGu())%> · <%= day10(l.getRegDate()) %> 시작</small></span>
      <span class="a">
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=<%=l.getLinkNo()%>">대화<% if (l.getUnreadCount() > 0) { %><span class="unread"><%=l.getUnreadCount()%></span><% } %></a>
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/matchDetail.jsp?link_no=<%=l.getLinkNo()%>">상세</a>
      </span>
    </div>
<%   } %>
<%   if (links.size() > 0) { %>
    <div class="pager">
<%     int from = Math.max(1, nowPage - 4), to = Math.min(totalPage, from + 9);
       if (nowPage > 1) { %><a href="?tab=<%=tab%>&nowPage=<%=nowPage - 1%>">이전</a><% }
       for (int pg = from; pg <= to; pg++) { %><a class="<%= pg == nowPage ? "on" : "" %>" href="?tab=<%=tab%>&nowPage=<%=pg%>"><%=pg%></a><% }
       if (nowPage < totalPage) { %><a href="?tab=<%=tab%>&nowPage=<%=nowPage + 1%>">다음</a><% } %>
    </div>
<%   } %>
<% } %>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
