<%@page import="careshare.community.CommentBean"%>
<%@page import="careshare.community.AnswerBean"%>
<%@page import="careshare.community.AnswerMgr"%>
<%@page import="careshare.community.BoardBean"%>
<%@page import="careshare.community.BoardMgr"%>
<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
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

HashMap<String, Number> reviewSummary = amgr.getReviewSummary(agencyNo);
double avgSatisfaction = reviewSummary.get("avgSatisfaction").doubleValue();
int reviewCount = reviewSummary.get("reviewCount").intValue();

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

// 답변률
int answerRate = 0;
if(totalRecord > 0){
	answerRate = (int)Math.round((double)(totalRecord - unansweredCount) / totalRecord * 100);
}

int totalPage = (int)Math.ceil((double)totalRecord / numPerPage);

if (nowPage < 1) nowPage = 1;
if (totalPage > 0 && nowPage > totalPage) nowPage = totalPage;

int start = (nowPage - 1) * numPerPage;

Vector<BoardBean> qlist = bmgr.listAgencyQnaPage(agencyNo, start, numPerPage);

// 후기 목록 페이징
int reviewPage = 1;

try {
	reviewPage = Integer.parseInt(request.getParameter("reviewPage"));
} catch (Exception e) {}

int totalReview = bmgr.countAgencyReview(agencyNo);
int totalReviewPage =
		(int)Math.ceil((double)totalReview / numPerPage);

if (reviewPage < 1) reviewPage = 1;
if (totalReviewPage > 0 && reviewPage > totalReviewPage) {
	reviewPage = totalReviewPage;
}

int reviewStart = (reviewPage - 1) * numPerPage;
Vector<BoardBean> reviewList = bmgr.listAgencyReviewPage(agencyNo, reviewStart, numPerPage);

PageText pageTxt = new PageText("share/qnamanage", "ADMIN".equals(session.getAttribute("typeKey")));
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
.stars2{color:#f0b429; display: flex; gap: 2px; margin-left: auto;} /* 후기 별점 수정*/
.stars2 svg{width: 17px; height: 17px; display: block;} /* 별 아이콘 크기 */
.sum2{display:flex;gap:16px;margin-bottom:20px}
.sum2 .s{flex:1;background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:18px 20px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.sum2 .s .lb{font-size:13px;color:var(--sub);margin-bottom:7px}
.sum2 .s .nm{font-size:27px;font-weight:800;letter-spacing:-.04em;line-height:1}
.sum2 .s .nm.star{color:#c99a1f}

/* 사진 및 태그 style */
.review-tags{
    display:flex;
    flex-wrap:wrap;
    gap:6px;
    margin:0 0 12px;
}

.review-tag{
    display:inline-block;
    padding:5px 9px;
    border-radius:999px;
    background:var(--bg);
    font-size:12px;
    color:var(--mint-dark);
    font-weight:700;
}

.review-images{
    display:flex;
    flex-wrap:wrap;
    gap:8px;
    margin:0 0 14px;
}

.review-images img{
    width:100px;
    height:100px;
    object-fit:cover;
    border-radius:8px;
    border:1px solid var(--line);
}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">복지용구 &nbsp;›&nbsp; <b>후기·질문 관리</b></div>
    <h1><%=pageTxt.text("share.qnamanage.head.title")%></h1>
    <p><%=pageTxt.text("share.qnamanage.head.desc")%></p>
  </div>
</section>

<main>
  <div class="sum2">
    <div class="s"><div class="lb">평균 평점</div><div class="nm star"><%=avgSatisfaction%></div></div>
    <div class="s"><div class="lb">받은 후기</div><div class="nm"><%=reviewCount%></div></div>
    <div class="s"><div class="lb">답 없는 질문</div><div class="nm" style="color:#b5613a"><%=unansweredCount%></div></div>
    <div class="s"><div class="lb">답변률</div><div class="nm"><%=answerRate%>%</div></div>
  </div>

  <div class="tabs" style="margin-bottom:16px">
    <a class="<%= "qna".equals(tab)?"on":"" %>"    href="?tab=qna">질문 <b><%=totalRecord%></b></a>
    <a class="<%= "review".equals(tab)?"on":"" %>" href="?tab=review">후기 <b><%=reviewCount%></b></a>
  </div>

  <% if ("review".equals(tab)) { %>
  <%-- 후기 목록 : 기관이 답글을 단다 --%>
  		<%if(reviewList.size() == 0) {%>
  				<div class="empty"><%=pageTxt.text("share.qnamanage.review.empty")%></div>
  		<%}else { 
  				for(int i = 0; i < reviewList.size(); i++){
  					BoardBean review = reviewList.get(i);
  		%>
  				<% 
  					Vector<UploadFileBean> reviewFiles = bmgr.getBoardFiles(review.getBoardNo());
  					Vector<CommentBean> commentList = bmgr.getCommentList("BOARD", review.getBoardNo());
  					CommentBean agencyComment = null;
  					
  					for(CommentBean comment : commentList){
  						if(memberId.equals(comment.getMemberId())){
  							agencyComment = comment;
  							break;
  						}
  					}
  				%>
  					<div class="item">
  						<div class="ih">
  							<div>
  								<strong><%=escapeHtml(review.getTitle())%></strong>
  								<div class="pd">
  									<%=escapeHtml(review.getMemberId())%> · <%=review.getRegDate()%>
  								</div>
  							</div>
	  						<div class="stars2">
	  							<%for(int s = 1; s <= 5; s++){ 
	  									if(s <= review.getSatisfaction()){
	  							%>
	  										<!-- 채워진 별 -->
	  										<svg viewBox="0 0 24 24" aria-hidden="true">
                								<path d="M12 2.5l2.9 5.88 6.49.94-4.7 4.58 1.11 6.47L12 17.32l-5.8 3.05 1.11-6.47-4.7-4.58 6.49-.94L12 2.5z"
                      									fill="currentColor"/>
            								</svg>
	  								<%}else{ %>
	  										<!-- 빈 별 -->
	  										<svg viewBox="0 0 24 24" aria-hidden="true">
                								<path d="M12 2.5l2.9 5.88 6.49.94-4.7 4.58 1.11 6.47L12 17.32l-5.8 3.05 1.11-6.47-4.7-4.58 6.49-.94L12 2.5z"
                      									fill="none" stroke="currentColor" stroke-width="1.8"/>
            								</svg>
	  									<%} %>
	  							<%} %>
	  						</div>		
  						</div>
  						<div class="ic"><%=escapeHtml(review.getContent())%></div>
  						<%-- 상황 태그 --%>
						<%
							String tagNames = review.getTagNames();
							if(tagNames != null && !tagNames.trim().isEmpty()){
							    String[] tags = tagNames.split(",");
						%>
    							<div class="review-tags">
        							<% for(String tag : tags){ %>
            							<span class="review-tag">#<%=escapeHtml(tag)%></span>
        							<% } %>
    							</div>
						<%}%>

						<%-- 첨부 사진 --%>
						<% if(reviewFiles.size() > 0){ %>
						    <div class="review-images">
						        <% for(UploadFileBean file : reviewFiles){ %>
						            <img src="<%=request.getContextPath()%>/community/boardImage.jsp?file_no=<%=file.getFileNo()%>">
						        <% } %>
						    </div>
						<% } %>
						
  						<%if(agencyComment != null){ %>
    						<div class="ans">
	        					<i>기관</i>
	        					<span>
	            					<%=escapeHtml(agencyComment.getContent())%>
	            					<span class="tm2"><%=agencyComment.getRegDate()%></span>
	        					</span>
    						</div>
						<%}else { %>
    						<form class="wf" method="post" action="<%=request.getContextPath()%>/share/answerProc.jsp">
        						<input type="hidden" name="target_no" value="<%=review.getBoardNo()%>">
        						<input type="hidden" name="type" value="review">
								<textarea name="content" placeholder="후기에 답글을 작성해 주세요."></textarea>
        						<div class="bl">
            						<button type="submit" class="btn btn-primary btn-sm">답글 등록</button>
        						</div>
    						</form>
						<%} %>
  					</div>
  		<%
  				}
  			} 
  		%>
  <% } else { %>
  <%-- 질문 목록 --%>
  <%if(qlist.size() == 0){ %>
    	<div class="item">
    		<p class="ic" style="margin: 0"><%=pageTxt.text("share.qnamanage.question.empty")%></p>
    	</div>
    <%}else {
    		for(int i = 0; i < qlist.size(); i++){
    			BoardBean qbean = qlist.get(i);
    			
    			Vector<AnswerBean> answerList = answerMgr.getAnswerList(qbean.getBoardNo());
    			boolean hasAnswer = answerList.size() > 0;
    %>
    	<div class="item <%=hasAnswer ? "" : "no-ans"%>">
    		<div class="ih">
    			<b><%=escapeHtml(qbean.getMemberId())%></b>
    			<span class="tm"><%=qbean.getRegDate()%></span>
    			<%if(!hasAnswer){ %>
    				<span class="badge b-yellow">답 없음</span>
    			<%} %>
    		</div>
    		<p class="ic">
    			<b><%=escapeHtml(qbean.getTitle())%></b><br>
    			<%=escapeHtml(qbean.getContent())%>
    		</p>
    		<%if(hasAnswer){ 
    				AnswerBean answer = answerList.get(0);
    		%>
    			<div class="ans">
    				<i>기관</i>
    				<span>
    					<%=escapeHtml(answer.getContent())%>
    					<span class="tm2"><%=answer.getRegDate()%></span>
    				</span>
    			</div>
    		<%}else { %>
	    		<form class="wf" method="post" action="<%=request.getContextPath()%>/share/answerProc.jsp">
	    			<input type="hidden" name="target_no" value="<%=qbean.getBoardNo()%>">
	    			<input type="hidden" name="type" value="qna">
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
	<% if ("qna".equals(tab) && totalPage > 0) { %>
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
	<%
		int reviewTotalBlock = (int)Math.ceil((double)totalReviewPage / pagePerBlock);
		int reviewNowBlock = (int)Math.ceil((double)reviewPage / pagePerBlock);
		int reviewPageStart = (reviewNowBlock - 1) * pagePerBlock + 1;
		int reviewPageEnd = Math.min(reviewPageStart + pagePerBlock - 1, totalReviewPage);
	%>
	<% if ("review".equals(tab) && totalReviewPage > 0) { %>
		<div class="pager">
			<%-- 이전 페이지 블록 --%>
			<% if (reviewNowBlock > 1) { %>
				<a href="qnaManage.jsp?tab=review&reviewPage=<%=reviewPageStart - 1%>">
					이전
				</a>
			<% } %>
	
			<%-- 페이지 번호 --%>
			<% for (int p = reviewPageStart; p <= reviewPageEnd; p++) { %>
				<a class="<%=p == reviewPage ? "on" : ""%>"
				   href="qnaManage.jsp?tab=review&reviewPage=<%=p%>">
					<%=p%>
				</a>
			<% } %>
	
			<%-- 다음 페이지 블록 --%>
			<% if (reviewNowBlock < reviewTotalBlock) { %>
				<a href="qnaManage.jsp?tab=review&reviewPage=<%=reviewPageEnd + 1%>">
					다음
				</a>
			<% } %>
		</div>
	<%}%>
</main>

<%@ include file="/inc/bottom.jsp" %>
