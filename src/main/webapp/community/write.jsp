<%@page import="careshare.common.TagBean"%>
<%@page import="careshare.common.TagMgr"%>
<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.community.*" %>
<%
/* 화면 20 · 게시글 작성   담당 : 쉐어 ②
   기능 : CMU-04, CMU-13, CMU-16 / 테이블 : board, board_tag, upload_file
   ── board_no 가 오면 고치기, 없으면 새 글.
   ── enctype multipart 라 파라미터는 multi.getParameter() 로 받는다. */
   
request.setAttribute("menu",  "community");
request.setAttribute("title", "글 쓰기");
if (session.getAttribute("idKey") == null) { response.sendRedirect(request.getContextPath()+"/member/login.jsp"); return; }
String boardNo = request.getParameter("board_no");
boolean isEdit = (boardNo != null && !"".equals(boardNo));
String cat = request.getParameter("cat");
if (cat == null) cat = "QNA";

String boardTitle = "";
String boardContent = "";

BoardMgr bmgr = new BoardMgr();
Vector<BoardCategoryBean> categoryList = bmgr.getCategoryList();

TagMgr tMgr = new TagMgr();
Vector<TagBean> sitTags = tMgr.listTag("SITUATION");
Vector<String> selectedTags = new Vector<String>();
%>
<%@ include file="/inc/top.jsp" %>
<%
/* 수정인 경우 본인이 작성한 게시글 조회 */
if(isEdit){
	try{
		int no = Integer.parseInt(boardNo);
		
		BoardBean bean = bmgr.getBoard(no, idKey);

        if (bean == null) {
            response.sendRedirect(request.getContextPath() + "/community/list.jsp");
            return;
        }

        cat = bean.getCategory();
        boardTitle = bean.getTitle();
        boardContent = bean.getContent();
        
        selectedTags = bmgr.getBoardTagCodes(no);

    } catch (NumberFormatException e) {
        response.sendRedirect(request.getContextPath() + "/community/list.jsp");
        return;
    }
}
%>

<style>
main{width:840px;margin:0 auto;padding:30px 0 120px}
.form-sec textarea{min-height:300px;line-height:1.85}
.cnt2{text-align:right;font-size:12px;color:#9ba7a4;margin-top:6px}
.tipbox{background:var(--mint-soft);border-radius:var(--r-sm);padding:14px 16px;font-size:13px;
  color:#2c7d70;line-height:1.75;margin-bottom:18px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">커뮤니티 &nbsp;›&nbsp; <b><%= isEdit ? "글 고치기" : "글 쓰기" %></b></div>
    <h1><%= isEdit ? "글 고치기" : "글 쓰기" %></h1>
    <p>겪어 보신 것을 나눠 주시면 같은 상황의 다른 분들에게 큰 도움이 됩니다.</p>
  </div>
</section>

<main>
  <div class="tipbox">
    상황 태그를 붙여 주시면 같은 상황을 겪는 분들이 이 글을 찾을 수 있고,
    그 상황의 돌보미와 복지용구로도 이어집니다.
  </div>

<form method="post" enctype="multipart/form-data" action="<%=request.getContextPath()%>/community/boardProc.jsp">
  <% if (isEdit) { %><input type="hidden" name="board_no" value="<%=boardNo%>"><% } %>

  <div class="form-sec">
    <h2>어떤 글인가요<span class="req">*</span></h2>
    <div class="seg">
      <%for(BoardCategoryBean cbean : categoryList){ %>
      		<label>
      			<input type="radio" name="category" value="<%=cbean.getCategory()%>" <%=cbean.getCategory().equals(cat) ? "checked" : ""%>>
      			<span><%=cbean.getCatName()%></span>
      		</label>
      <%}%>
    </div>
  </div>

  <div class="form-sec">
    <h2>제목<span class="req">*</span></h2>
    <div class="field">
      <input type="text" name="title" maxlength="100" id="ti" value="<%=boardTitle%>"
             placeholder="예 : 치매 초기 아버지, 처음 한 달에 알아 두면 좋은 것들" required>
      <div class="cnt2"><span id="tc">0</span> / 100</div>
    </div>
  </div>

  <div class="form-sec">
    <h2>상황 태그</h2>
    <p class="sh">최대 3개까지 고르실 수 있습니다. 관리자가 등록한 태그만 쓸 수 있습니다.</p>
    <div class="choice-grid" id="tags">
      <%for(int i = 0; i < sitTags.size(); i++) {
      		TagBean tag = sitTags.get(i);
      %>
      		<label>
      			<input type="checkbox" name="tag" value="<%=tag.getTagCode()%>"  
      				<%=selectedTags.contains(tag.getTagCode()) ? "checked" : ""%>>
      			<span><%=tag.getTagName()%></span>
      		</label>
      <%} %>
    </div>
  </div>

  <div class="form-sec">
    <h2>내용<span class="req">*</span></h2>
    <div class="field">
      <textarea name="content" id="ct" placeholder="어떤 일이 있었는지, 어떻게 하셨는지 적어 주세요." required><%=boardContent%></textarea>
      <div class="cnt2"><span id="cc">0</span>자</div>
    </div>
  </div>

  <div class="form-sec">
    <h2>사진</h2>
    	<div class="file-box">
    		<div style="display: flex; flex-direction: column; gap:10px; align-items: center;">
    			<input type="file" name="upfile1" accept="image/*">
    			<input type="file" name="upfile2" accept="image/*">
    			<input type="file" name="upfile3" accept="image/*">
    		</div>
    		<p class="sh">최대 3장, 한 개당 5MB 까지 올리실 수 있습니다.</p>
    		<p>사진에 얼굴이나 주소가 나오지 않게 해 주세요.</p>
    	</div>
  </div>

  <div class="foot-bar">
    <div class="fi">
      <span class="msg">올리신 글은 언제든 고치거나 지우실 수 있습니다.</span>
      	<%if(isEdit){ %>
      		<button type="submit" class="btn btn-ghost" name="act" value="delete" formnovalidate onclick="return confirm('글을 삭제하시겠습니까?');">
      			삭제
      		</button>
      	<%}%>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/community/list.jsp">취소</a>
      <button type="submit" class="btn btn-primary" name="act" value="<%= isEdit ? "update" : "insert" %>"><%= isEdit ? "고치기" : "올리기" %></button>
    </div>
  </div>
</form>
</main>

<script>
document.getElementById('ti').addEventListener('input', function(){
  document.getElementById('tc').textContent = this.value.length;
});
document.getElementById('ct').addEventListener('input', function(){
  document.getElementById('cc').textContent = this.value.length;
});
/* 태그는 3개까지만 */
document.querySelectorAll('#tags input').forEach(function(c){
  c.addEventListener('change', function(){
    var n = document.querySelectorAll('#tags input:checked').length;
    if (n > 3) { this.checked = false; }
  });
});
</script>

<%@ include file="/inc/bottom.jsp" %>
