<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%!
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
	}
	/* 마지막 메시지 시각 — 오늘이면 시:분, 아니면 월-일 */
	static String when(String dt) {
		if (dt == null || dt.length() < 16) return "";
		String today = java.time.LocalDate.now().toString();
		return dt.substring(0, 10).equals(today) ? dt.substring(11, 16) : dt.substring(5, 10);
	}
	static String cut(String s, int n) {
		if (s == null) return "";
		String one = s.replace("\r", " ").replace("\n", " ");
		return one.length() > n ? one.substring(0, n) + "…" : one;
	}
%>
<%
/* 화면 7-1 · 매칭 대화방 (대화방 목록)   담당 : 케어 ②
   기능 : MAT-06 / 테이블 : care_link, care_request, chat_message, member
   ── 보호자와 돌보미만 쓴다. 돌보미는 "내가 보호자인 대화" 와 "내가 돌보미인 대화" 를 골라 보고,
      보호자 회원은 보호자 대화만 있다.
   ── 보기 : 진행 중 / 안 읽은 채팅(안 읽은 메시지가 있는 진행 중 대화) / 종료된 채팅.
      종료된 대화는 "종료된 채팅" 을 골랐을 때만 보인다. 정렬은 마지막 메시지가 최근인 순 / 오래된 순.
   ── 상대 이름은 매칭이 확정되기 전(취소된 뒤 포함)에는 가려서 보인다. */
request.setAttribute("menu",  "chat");
request.setAttribute("title", "매칭 대화방");

String myId   = (String) session.getAttribute("idKey");
String myType = (String) session.getAttribute("typeKey");
if (myId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?url="
	    + java.net.URLEncoder.encode("/care/chatList.jsp", "UTF-8"));
	return;
}
if (!"USER".equals(myType) && !"CAREGIVER".equals(myType)) {        // 기관·관리자는 쓰지 않는다
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}
boolean isCgvMember = "CAREGIVER".equals(myType);

/* 만료된 요청서의 문의·제안 연결은 닫고, 계약 기간이 끝난 확정 매칭은 보호자에게 알린다 */
new RequestMgr().expireOld();
ChatMgr mgr = new ChatMgr();
new MatchMgr().notifyContractEnded(myId);

String role = request.getParameter("role");
if (!"CARE".equals(role) && !"GUARD".equals(role)) role = isCgvMember ? "CARE" : "GUARD";
if (!isCgvMember) role = "GUARD";                                    // 보호자 회원은 보호자 대화뿐이다

String view = request.getParameter("view");
if (!"unread".equals(view) && !"ended".equals(view)) view = "active";
String viewCode = "unread".equals(view) ? "UNREAD" : "ended".equals(view) ? "ENDED" : "ACTIVE";
String sort = "old".equals(request.getParameter("sort")) ? "old" : "new";

int nowPage = 1;
try { nowPage = Integer.parseInt(request.getParameter("nowPage")); } catch (Exception e) {}
final int PER = 10;

int cntActive = mgr.countRoom(myId, role, "ACTIVE");
int cntUnread = mgr.countRoom(myId, role, "UNREAD");
int cntEnded  = mgr.countRoom(myId, role, "ENDED");
int total = "unread".equals(view) ? cntUnread : "ended".equals(view) ? cntEnded : cntActive;
int totalPage = Math.max(1, (total + PER - 1) / PER);
if (nowPage < 1) nowPage = 1;
if (nowPage > totalPage) nowPage = totalPage;
Vector<CareLinkBean> rooms = mgr.listRoom(myId, role, viewCode, sort, (nowPage - 1) * PER, PER);

/* 역할 탭 옆에 보여 줄 안 읽은 메시지 수 */
int unreadGuard = mgr.countUnreadMessage(myId, "GUARD");
int unreadCare  = isCgvMember ? mgr.countUnreadMessage(myId, "CARE") : 0;
int endedWait   = "GUARD".equals(role) ? new MatchMgr().countContractEnded(myId) : 0;
String today = java.time.LocalDate.now().toString();

String qBase = "role=" + role;
%>
<% PageText pageTxt = new PageText("care/chatlist", "ADMIN".equals(session.getAttribute("typeKey"))); %>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1100px;margin:0 auto;padding:30px 0 80px}
.roles{display:flex;gap:8px;margin-bottom:16px}
.roles a{display:flex;align-items:center;gap:8px;padding:11px 22px;border:1px solid var(--line);border-radius:var(--r-sm);
  background:#fff;font-size:15px;font-weight:700;color:#5b6b68;text-decoration:none}
.roles a.on{background:var(--mint);border-color:var(--mint);color:#fff}
.roles .nb{background:var(--danger);color:#fff;border-radius:var(--r-pill);font-size:11px;font-weight:700;padding:1px 7px}
.bar{display:flex;align-items:center;gap:12px;margin-bottom:14px;flex-wrap:wrap}
.bar .tabs{margin-bottom:0}
.bar .sorts{margin-left:auto;display:flex;gap:6px}
.bar .sorts a{font-size:13px;color:#8a9694;text-decoration:none;padding:6px 10px;border-radius:var(--r-pill)}
.bar .sorts a.on{background:var(--mint-soft);color:var(--mint-dark);font-weight:700}
.rooms{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.rm{display:flex;gap:14px;align-items:center;padding:16px 22px;border-bottom:1px solid #f0f4f3;text-decoration:none;color:inherit}
.rm:last-child{border-bottom:0}
.rm:hover{background:#fbfdfc}
.rm .av{width:46px;height:46px;border-radius:50%;flex:none;background:#dcf2ed;color:#237f72;display:grid;place-items:center;font-size:16px;font-weight:800}
.rm .tx{flex:1;min-width:0}
.rm .tx b{font-size:15px;display:flex;align-items:center;gap:8px}
.rm .tx .sub{font-size:12px;color:#8a9694;margin-top:3px}
.rm .tx .last{font-size:13px;color:#5b6b68;margin-top:5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.rm .meta{flex:none;text-align:right;display:flex;flex-direction:column;align-items:flex-end;gap:8px}
.rm .meta small{font-size:12px;color:#9ba7a4}
.rm .un{background:var(--danger);color:#fff;border-radius:var(--r-pill);font-size:12px;font-weight:700;padding:2px 9px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">매칭 대화방 &nbsp;›&nbsp; <b><%= "CARE".equals(role) ? "돌보미로서" : "보호자로서" %></b></div>
    <h1><%= pageTxt.text("care.chatlist.head.title") %></h1>
    <p><%= pageTxt.text("care.chatlist.head.desc") %></p>
  </div>
</section>

<main>
  <div class="roles">
    <a class="<%= "GUARD".equals(role) ? "on" : "" %>" href="?role=GUARD">보호자<% if (unreadGuard > 0) { %><span class="nb"><%= unreadGuard > 99 ? "99+" : String.valueOf(unreadGuard) %></span><% } %></a>
<% if (isCgvMember) { %>
    <a class="<%= "CARE".equals(role) ? "on" : "" %>" href="?role=CARE">돌보미<% if (unreadCare > 0) { %><span class="nb"><%= unreadCare > 99 ? "99+" : String.valueOf(unreadCare) %></span><% } %></a>
<% } %>
  </div>

<% if (endedWait > 0) { %>
  <div class="notice-line">돌봄 기간이 끝난 확정 매칭이 <b style="margin:0 3px"><%=endedWait%></b>건 있습니다. 대화를 열어 매칭 상세에서 완료를 확인하면 후기를 남길 수 있습니다.</div>
<% } %>

  <div class="bar">
    <div class="tabs">
      <a class="<%= "active".equals(view) ? "on" : "" %>" href="?<%=qBase%>&view=active&sort=<%=sort%>">진행 중<span class="n"><%=cntActive%></span></a>
      <a class="<%= "unread".equals(view) ? "on" : "" %>" href="?<%=qBase%>&view=unread&sort=<%=sort%>">안 읽은 채팅<span class="n"><%=cntUnread%></span></a>
      <a class="<%= "ended".equals(view) ? "on" : "" %>"  href="?<%=qBase%>&view=ended&sort=<%=sort%>">종료된 채팅<span class="n"><%=cntEnded%></span></a>
    </div>
    <div class="sorts">
      <a class="<%= "new".equals(sort) ? "on" : "" %>" href="?<%=qBase%>&view=<%=view%>&sort=new">최신 대화 순</a>
      <a class="<%= "old".equals(sort) ? "on" : "" %>" href="?<%=qBase%>&view=<%=view%>&sort=old">오래된 순</a>
    </div>
  </div>

<% if (rooms.size() == 0) { %>
  <div class="empty">
    <p><%= "ended".equals(view) ? pageTxt.text("care.chatlist.empty.ended") : "unread".equals(view) ? pageTxt.text("care.chatlist.empty.unread") : pageTxt.text("care.chatlist.empty.active") %></p>
    <span><%= "CARE".equals(role) ? pageTxt.text("care.chatlist.empty.desc.care") : pageTxt.text("care.chatlist.empty.desc.guard") %></span>
  </div>
<% } else { %>
  <div class="rooms">
<%
for (CareLinkBean l : rooms) {
  String nm = l.getCaregiverName();                                  // 이미 확정 전이면 가려져 있다
  String first = (nm == null || nm.length() == 0) ? "?" : nm.substring(0, 1);
  boolean reviewed = l.getRating() > 0;
  String label = MatchMgr.statusLabel(l.getStatus(), l.getRequestStatus(), reviewed);
  boolean ended = MatchMgr.isEnded(l.getStatus(), l.getRequestStatus(), reviewed);
  boolean waitConfirm = "GUARD".equals(role) && "ACCEPTED".equals(l.getStatus()) && "MATCHED".equals(l.getRequestStatus())
                        && l.getOfferEnd() != null && l.getOfferEnd().length() >= 10 && l.getOfferEnd().substring(0, 10).compareTo(today) < 0;
  String tname = "SENIOR".equals(l.getTargetType()) ? "어르신" : "DISABLED".equals(l.getTargetType()) ? "장애가 있는 가족"
               : "INFANT".equals(l.getTargetType()) ? "아이" : "돌봄";
  String badge = ended ? "b-gray" : "ACCEPTED".equals(l.getStatus()) ? "b-mint" : "OFFERED".equals(l.getStatus()) ? "b-yellow" : "b-gray";
%>
    <a class="rm" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=<%=l.getLinkNo()%>">
      <span class="av"><%=h(first)%></span>
      <span class="tx">
        <b><%=h(nm)%> <%= "CARE".equals(role) ? "보호자" : "돌보미" %>
          <span class="badge <%=badge%>"><%=label%></span>
<%   if (waitConfirm) { %><span class="badge b-danger">완료 확인 필요</span><% } %></b>
        <div class="sub">요청서 #<%=l.getRequestNo()%> · <%=h(tname)%> · <%=h(l.getGu())%></div>
        <div class="last"><%= l.getLastMsg() == null ? "아직 주고받은 메시지가 없습니다" : h(cut(l.getLastMsg(), 80)) %></div>
      </span>
      <span class="meta">
        <small><%=when(l.getLastDate())%></small>
<%   if (l.getUnreadCount() > 0) { %><span class="un"><%= l.getUnreadCount() > 99 ? "99+" : String.valueOf(l.getUnreadCount()) %></span><% } %>
      </span>
    </a>
<% } %>
  </div>

  <div class="pager">
<%   int from = Math.max(1, nowPage - 4), to = Math.min(totalPage, from + 9);
     String pq = "?" + qBase + "&view=" + view + "&sort=" + sort;
     if (nowPage > 1) { %><a href="<%=pq%>&nowPage=<%=nowPage - 1%>">이전</a><% }
     for (int p = from; p <= to; p++) { %><a class="<%= p == nowPage ? "on" : "" %>" href="<%=pq%>&nowPage=<%=p%>"><%=p%></a><% }
     if (nowPage < totalPage) { %><a href="<%=pq%>&nowPage=<%=nowPage + 1%>">다음</a><% } %>
  </div>
<% } %>
</main>

<%@ include file="/inc/bottom.jsp" %>
