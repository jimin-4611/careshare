<%@page import="careshare.community.AnswerBean"%>
<%@page import="careshare.community.AnswerMgr"%>
<%@page import="careshare.community.BoardBean"%>
<%@page import="careshare.community.BoardMgr"%>
<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
<%
/* 화면 23 · 후기·질문 관리   담당 : 쉐어 ②
   기능 : MYP-07 / 테이블 : answer, comment, rental, agency
   ── 기관이 받은 질문에 답하고, 후기에 답글을 다는 화면. */
request.setAttribute("menu",  "share");
request.setAttribute("title", "후기·질문 관리");
if (!"AGENCY".equals(session.getAttribute("typeKey"))) { response.sendRedirect(request.getContextPath()+"/index.jsp"); return; }
String tab = request.getParameter("tab");
if (tab == null) tab = "qna";

String memberId = (String)session.getAttribute("idKey");

AgencyMgr amgr = new AgencyMgr();
AgencyBean abean = amgr.getAgencyByMemberId(memberId);

int agencyNo = 0;

if(abean != null){
	agencyNo = abean.getAgencyNo();
}

BoardMgr bmgr = new BoardMgr();
AnswerMgr answerMgr = new AnswerMgr();

// 질문 목록 페이징
int nowPage = 1;
int numPerPage = 5;
int pagePerBlock = 5;

try {
	nowPage = Integer.parseInt(request.getParameter("nowPage"));
} catch (Exception e) {}

int totalRecord = bmgr.countAgencyQna(agencyNo);
int unansweredCount = bmgr.countUnansweredAgencyQna(agencyNo);
int totalPage = (int)Math.ceil((double)totalRecord / numPerPage);

if (nowPage < 1) nowPage = 1;
if (totalPage > 0 && nowPage > totalPage) nowPage = totalPage;

int start = (nowPage - 1) * numPerPage;

Vector<BoardBean> qlist = bmgr.listAgencyQna(agencyNo, start, numPerPage);
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:900px;margin:0 auto;padding:30px 0 80px}
.item{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:22px 24px;margin-bottom:14px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.item.no-ans{border-color:#f0e0bd;background:#fffdf8}
.ih{display:flex;align-items:center;gap:10px;margin-bottom:11px}
.ih b{font-size:14px}
.ih .pd{font-size:13px;color:var(--sub)}
.ih .tm{margin-left:auto;font-size:12px;color:#9ba7a4}
.ic{font-size:14px;line-height:1.8;color:#44544f;margin:0 0 14px}
.ans{background:var(--bg);border-radius:var(--r-sm);padding:14px 16px;font-size:14px;
  color:#44544f;line-height:1.75;display:flex;gap:10px}
.ans i{font-style:normal;font-weight:800;color:var(--mint-dark);flex:none}
.ans .tm2{font-size:12px;color:#9ba7a4;margin-top:7px;display:block}
.wf{margin-top:12px}
.wf textarea{min-height:88px}
.wf .bl{display:flex;gap:8px;justify-content:flex-end;margin-top:9px}
.stars2{color:#f0b429;font-size:14px;font-weight:700;letter-spacing:1px}
.sum2{display:flex;gap:16px;margin-bottom:20px}
.sum2 .s{flex:1;background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:18px 20px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.sum2 .s .lb{font-size:13px;color:var(--sub);margin-bottom:7px}
.sum2 .s .nm{font-size:27px;font-weight:800;letter-spacing:-.04em;line-height:1}
.sum2 .s .nm.star{color:#c99a1f}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">복지용구 &nbsp;›&nbsp; <b>후기·질문 관리</b></div>
    <h1>후기와 질문 관리</h1>
    <p>답변이 빠를수록 기관 평점이 올라갑니다.</p>
  </div>
</section>

<main>
  <div class="sum2">
    <div class="s"><div class="lb">평균 평점</div><div class="nm star">-</div></div>
    <div class="s"><div class="lb">받은 후기</div><div class="nm">-</div></div>
    <div class="s"><div class="lb">답 없는 질문</div><div class="nm" style="color:#b5613a"><%=unansweredCount%></div></div>
    <div class="s"><div class="lb">답변률</div><div class="nm">-</div></div>
  </div>

  <div class="tabs" style="margin-bottom:16px">
    <a class="<%= "qna".equals(tab)?"on":"" %>"    href="?tab=qna">질문 <b><%=totalRecord%></b></a>
    <a class="<%= "review".equals(tab)?"on":"" %>" href="?tab=review">후기 <b>-</b></a>
  </div>

  <% if ("review".equals(tab)) { %>
  <%-- 후기 목록 : 기관이 답글을 단다 --%>
  <div class="item">
    <div class="ih">
      <b>이○○</b><span class="stars2">★★★★★</span>
      <span class="pd">수동 휠체어 · 1개월</span>
      <span class="tm">2026-09-15</span>
    </div>
    <p class="ic">바로 다음 날 받을 수 있어서 좋았습니다. 상태도 깨끗했어요.</p>
    <div class="ans"><i>기관</i><span>좋게 봐 주셔서 감사합니다. 필요하시면 언제든 연락 주세요.
      <span class="tm2">2026-09-16</span></span></div>
  </div>
  <div class="item no-ans">
    <div class="ih">
      <b>박○○</b><span class="stars2">★★★☆☆</span>
      <span class="pd">전동 침대 · 3개월</span>
      <span class="tm">2026-09-10</span>
    </div>
    <p class="ic">물건은 괜찮았는데 설치 기사님이 예정보다 두 시간 늦게 오셨습니다.</p>
    <form class="wf" method="post" action="<%=request.getContextPath()%>/share/answerProc.jsp">
      <input type="hidden" name="type" value="REVIEW">
      <input type="hidden" name="target_no" value="88">
      <textarea name="content" placeholder="답글을 남겨 주세요."></textarea>
      <div class="bl"><button type="submit" class="btn btn-primary btn-sm">답글 달기</button></div>
    </form>
  </div>

  <% } else { %>
  <%-- 질문 목록 --%>
  <%if(qlist.size() == 0){ %>
    	<div class="item">
    		<p class="ic" style="margin: 0">등록된 질문이 없습니다.</p>
    	</div>
    <%}else {
    		for(int i = 0; i < qlist.size(); i++){
    			BoardBean qbean = qlist.get(i);
    			
    			Vector<AnswerBean> answerList = answerMgr.getAnswerList(qbean.getBoardNo());
    			boolean hasAnswer = answerList.size() > 0;
    %>
    	<div class="item <%=hasAnswer ? "" : "no-ans"%>">
    		<div class="ih">
    			<b><%=qbean.getMemberId()%></b>
    			<span class="tm"><%=qbean.getRegDate()%></span>
    			<%if(!hasAnswer){ %>
    				<span class="badge b-yellow">답 없음</span>
    			<%} %>
    		</div>
    		<p class="ic">
    			<b><%=qbean.getTitle()%></b><br>
    			<%=qbean.getContent()%>
    		</p>
    		<%if(hasAnswer){ 
    				AnswerBean answer = answerList.get(0);
    		%>
    			<div class="ans">
    				<i>기관</i>
    				<span>
    					<%=answer.getContent()%>
    					<span class="tm2"><%=answer.getRegDate()%></span>
    				</span>
    			</div>
    		<%}else { %>
	    		<form class="wf" method="post" action="<%=request.getContextPath()%>/community/answerProc.jsp">
	    			<input type="hidden" name="board_no" value="<%=qbean.getBoardNo()%>">
	    			<input type="hidden" name="from" value="agency">
	    			<textarea name="content" placeholder="답변을 적어 주세요."></textarea>
	    			<div class="bl">
	    				<button type="submit" class="btn btn-primary btn-sm">답변 등록</button>
	    			</div>
	    		</form>
	    	<%} %>
    	</div>
    <%
    	}
    }
    %>
    <%}%>

  	<%
		int totalBlock = (int)Math.ceil((double)totalPage / pagePerBlock);
		int nowBlock = (int)Math.ceil((double)nowPage / pagePerBlock);
		
		int pageStart = (nowBlock - 1) * pagePerBlock + 1;
		int pageEnd = Math.min(pageStart + pagePerBlock - 1, totalPage);
	%>
	<% if (totalPage > 0) { %>
		<div class="pager">
			<%-- 이전 페이지 블록 --%>
			<% if (nowBlock > 1) { %>
				<a href="qnaManage.jsp?tab=qna&nowPage=<%=pageStart - 1%>">이전</a>
			<% } %>

			<%-- 페이지 번호 --%>
			<% for (int p = pageStart; p <= pageEnd; p++) { %>
				<a class="<%=p == nowPage ? "on" : ""%>"
				   href="qnaManage.jsp?tab=qna&nowPage=<%=p%>">
					<%=p%>
				</a>
			<% } %>

			<%-- 다음 페이지 블록 --%>
			<% if (nowBlock < totalBlock) { %>
				<a href="qnaManage.jsp?tab=qna&nowPage=<%=pageEnd + 1%>">다음</a>
			<% } %>
		</div>
	<% } %>
</main>

<%@ include file="/inc/bottom.jsp" %>
