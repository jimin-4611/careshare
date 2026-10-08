<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>

<%!
private String escapeHtml(String value) {
    if (value == null) return "";

    return value
        .replace("&", "&amp;")
        .replace("<", "&lt;")
        .replace(">", "&gt;")
        .replace("\"", "&quot;")
        .replace("'", "&#39;");
}
%>

<%
/* 화면 21 · 알림 목록   담당 : 쉐어 ②
   기능 : NTF-03, NTF-04 / 테이블 : alarm, return_alert
   ── alarm 한 테이블에 케어·쉐어·커뮤니티 알림을 모두 담는다.
      alarm_type 으로 구분하고, link_url 로 해당 화면으로 보낸다. */
request.setAttribute("menu",  "");
request.setAttribute("title", "알림");

if (session.getAttribute("idKey") == null) { response.sendRedirect(request.getContextPath()+"/member/login.jsp"); return; }
String type = request.getParameter("type");
String readYn = request.getParameter("read");

/* 허용된 알림 유형만 사용 */
if (type != null && !"CARE".equals(type) && !"SHARE".equals(type) && !"COMM".equals(type)) {
    type = null;
}

/* 읽음 여부는 N만 필터로 허용 */
if (readYn != null && !"N".equals(readYn)) {
    readYn = null;
}

String loginId = (String) session.getAttribute("idKey");

AlarmMgr amgr = new AlarmMgr();

int pageSize = 10;
int nowPage = 1;

String nowPageStr = request.getParameter("nowPage");

if (nowPageStr != null && !nowPageStr.trim().isEmpty()) {
    try {
        nowPage = Integer.parseInt(nowPageStr);
    } catch (NumberFormatException e) {
        nowPage = 1;
    }
}

int totalRecord = amgr.getAlarmCount(loginId, type, readYn);
int totalPage = (int) Math.ceil((double) totalRecord / pageSize);

if (nowPage < 1) nowPage = 1;
if (totalPage > 0 && nowPage > totalPage) nowPage = totalPage;

int start = (nowPage - 1) * pageSize;

Vector<AlarmBean> alist = amgr.getAlarmList(loginId, type, readYn, start, pageSize);
int unreadCount = amgr.getUnreadCount(loginId);

PageText pageTxt = new PageText("alarm/list", "ADMIN".equals(session.getAttribute("typeKey")));
%>
<%@ include file="/inc/top.jsp" %>
<script>
	// 뒤로가기 시 캐시된 화면 대신 최신 알림 상태로 새로고침
	window.addEventListener("pageshow", function(event) {
		if (event.persisted) {
			location.reload();
		}
	});
</script>

<style>
main{width:840px;margin:0 auto;padding:30px 0 80px}
.hd{display:flex;align-items:center;margin-bottom:16px}
.hd .tabs{flex:1}
.al{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.a2{display:flex;gap:15px;align-items:flex-start;padding:18px 22px;border-bottom:1px solid #f0f4f3;
  text-decoration:none;color:inherit}
.a2:last-child{border-bottom:0}
.a2:hover{background:#fbfdfc}
.a2.new{background:var(--mint-soft)}
.a2.new:hover{background:#daf0eb}
.a2 .ic{width:38px;height:38px;border-radius:12px;flex:none;display:grid;place-items:center;
  font-size:12px;font-weight:800}
.a2 .ic.care{background:#dcf2ed;color:#237f72}
.a2 .ic.share{background:#fdf0d9;color:#96731c}
.a2 .ic.comm{background:#e6ecfa;color:#3f5691}
.a2 .ic.sys{background:#f0f4f3;color:#7b8a87}
.a2 .ic.danger{background:#fbe3da;color:#a8512e}
.a2 .t{flex:1;min-width:0}
.a2 .t b{font-size:14px;display:block;margin-bottom:4px}
.a2 .t p{margin:0;font-size:13px;color:var(--sub);line-height:1.65}
.a2 .tm{flex:none;font-size:12px;color:#9ba7a4;padding-top:2px}
.a2 .dot{width:7px;height:7px;border-radius:50%;background:var(--mint);flex:none;margin-top:8px}
.nonebox{padding:70px 20px;text-align:center;color:#9ba7a4;font-size:15px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <h1><%=pageTxt.text("alarm.list.head.title")%></h1>
    <p><%=pageTxt.text("alarm.list.head.desc")%></p>
  </div>
</section>

<main>
  <div class="hd">
    <div class="tabs">
		<a class="<%= type == null && readYn == null ? "on" : "" %>" href="?">전체</a>
		<a class="<%= "CARE".equals(type) ? "on" : "" %>" href="?type=CARE">돌봄</a>
		<a class="<%= "SHARE".equals(type) ? "on" : "" %>" href="?type=SHARE">복지용구</a>
		<a class="<%= "COMM".equals(type) ? "on" : "" %>" href="?type=COMM">커뮤니티</a>
		<a class="<%= "N".equals(readYn) ? "on" : "" %>" href="?read=N">
			안 읽음 <b><%= unreadCount %></b>
		</a>
	</div>
    <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/alarm/alarmProc.jsp?act=readall">모두 읽음</a>
  </div>

	<div class="al">
		<%if (alist == null || alist.size() == 0) {%>
			<div class="nonebox"><%=pageTxt.text("alarm.list.empty")%></div>
		<% } else {
				for (AlarmBean alarm : alist) {
				String kindClass = "sys";
				String kindText = "알림";

				if ("MATCH".equals(alarm.getAlarmKind())) {
					kindClass = "care";
					kindText = "돌봄";
				} else if ("RENTAL".equals(alarm.getAlarmKind())) {
					kindClass = "share";
					kindText = "대여";
				} else if ("BOARD".equals(alarm.getAlarmKind())) {
					kindClass = "comm";
					kindText = "커뮤";
				}

				boolean isNew = "N".equals(alarm.getReadYn());
		%>

		<a class="a2<%=isNew ? " new" : ""%>"
			href="<%=request.getContextPath()%>/alarm/alarmProc.jsp?act=read&alarm_no=<%=alarm.getAlarmNo()%>">
			<span class="ic <%=kindClass%>"><%=kindText%></span> 
			<span class="t">
				<b><%=escapeHtml(alarm.getContent())%></b>
			</span> 
			<span class="tm"><%=alarm.getRegDate()%></span> 
			
			<%if (isNew) { %> 
				<span class="dot"></span> 
			<%}%>
		</a>
		<%
				}
			}
		%>
	</div>

	<%if (totalPage > 0) {%>
		<div class="pager">
	    	<% if (nowPage > 1) { %>
	        	<a href="?nowPage=<%=nowPage - 1%><%=type != null ? "&type=" + type : ""%><%=readYn != null ? "&read=" + readYn : ""%>">‹</a>
	    	<% } %>
	
	    	<%for (int i = 1; i <= totalPage; i++) {%>
	        	<a class="<%=nowPage == i ? "on" : ""%>"
	           		href="?nowPage=<%=i%><%=type != null ? "&type=" + type : ""%><%=readYn != null ? "&read=" + readYn : ""%>">
	            	<%=i%>
	        	</a>
	    	<%}%>
	
	    	<% if (nowPage < totalPage) { %>
	        	<a href="?nowPage=<%=nowPage + 1%><%=type != null ? "&type=" + type : ""%><%=readYn != null ? "&read=" + readYn : ""%>">›</a>
	    	<%}%>
		</div>
	<%}%>

  <p style="font-size:13px;color:var(--sub);margin-top:18px;line-height:1.8">
    <%=pageTxt.text("alarm.list.return.desc")%>
  </p>
</main>

<%@ include file="/inc/bottom.jsp" %>
