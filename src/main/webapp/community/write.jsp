<%@page import="careshare.share.RentalBean"%>
<%@page import="careshare.share.RentalMgr"%>
<%@page import="careshare.common.UploadFileBean"%>
<%@page import="careshare.common.TagBean"%>
<%@page import="careshare.common.TagMgr"%>
<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.community.*" %>
<%@ page import="careshare.common.PageText" %>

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
/* 화면 20 · 게시글 작성   담당 : 쉐어 ②
   기능 : CMU-04, CMU-13, CMU-16 / 테이블 : board, board_tag, upload_file
   ── board_no 가 오면 고치기, 없으면 새 글.
   ── enctype multipart 라 파라미터는 multi.getParameter() 로 받는다. */
   
request.setAttribute("menu",  "community");
request.setAttribute("title", "글 쓰기");
if (session.getAttribute("idKey") == null) { response.sendRedirect(request.getContextPath()+"/member/login.jsp"); return; }

/* 기관 회원은 커뮤니티 게시글을 작성하거나 수정할 수 없습니다. */
if ("AGENCY".equals(session.getAttribute("typeKey"))) {
    response.setContentType("text/html; charset=UTF-8");
    out.println("<script>alert('기관 회원은 커뮤니티 게시글을 작성할 수 없습니다.'); location.replace('"
            + request.getContextPath() + "/community/list.jsp');</script>");
    return;
}

String boardNo = request.getParameter("board_no");
boolean isEdit = (boardNo != null && !"".equals(boardNo));
String cat = request.getParameter("cat");
if (cat == null) cat = "QNA";

String boardTitle = "";
String boardContent = "";
int satisfaction = 5;

BoardMgr bmgr = new BoardMgr();
Vector<BoardCategoryBean> categoryList = bmgr.getCategoryList();

TagMgr tMgr = new TagMgr();
Vector<TagBean> sitTags = tMgr.listTag("SITUATION");
Vector<String> selectedTags = new Vector<String>();
Vector<UploadFileBean> boardFiles = new Vector<UploadFileBean>();
boolean isNotice = false;      // 고치는 글이 공지인지 (관리자의 공지 체크 칸에 쓴다)
PageText pageTxt = new PageText("community/write", "ADMIN".equals(session.getAttribute("typeKey")));
%>
<%@ include file="/inc/top.jsp" %>
<%
/* 후기 작성 모드 */
String rentalNoParam = request.getParameter("rental_no");
boolean isReview = false;
int rentalNo = 0;

if (rentalNoParam != null && !rentalNoParam.trim().equals("")) {
    try {
        rentalNo = Integer.parseInt(rentalNoParam);

        RentalMgr rentalMgr = new RentalMgr();
        RentalBean rental = rentalMgr.getRental(rentalNo);

        // 본인의 반납 완료 대여 건만 후기 작성 가능
        if (rental != null && idKey.equals(rental.getMemberId()) && "RETURNED".equals(rental.getStatus())) {
			
        	// 이미 후기를 작성한 대여 건인지 확인
        	if(bmgr.existsReview(rentalNo)){
%>
<script>
	alert("이미 후기를 작성한 대여 건입니다.");
	history.back();
</script>
<%
        return;
    }

    isReview = true;
    cat = "REVIEW";

} else {
%>
<script>
    alert("후기를 작성할 수 없는 대여 건입니다.");
    history.back();
</script>
<%
            return;
        }

    } catch (NumberFormatException e) {
%>
<script>
    alert("잘못된 대여 번호입니다.");
    history.back();
</script>
<%
        return;
    }
}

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
        isNotice = "PINNED".equals(bean.getStatus());
        boardTitle = bean.getTitle();
        boardContent = bean.getContent();
        
     	// 후기 수정
     	if ("REVIEW".equals(bean.getCategory())) {
		    rentalNo = bean.getRentalNo();
		    satisfaction = bean.getSatisfaction();
		
		    // 실제 대여 건에서 작성한 기관 물품 후기만 후기 전용 화면 사용
		    if (rentalNo > 0) {
		        isReview = true;
		    }
		}
        
        selectedTags = bmgr.getBoardTagCodes(no);
        boardFiles = bmgr.getBoardFiles(no);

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
  
/* 이미지 부분 style */
.existing-files{
    margin-bottom:20px;
}

.existing-file-list{
    display:flex;
    gap:14px;
    flex-wrap:wrap;
    margin-top:10px;
}

.existing-file{
    position:relative;
    width:150px;
    height:150px;
    cursor:pointer;
}

.existing-file img{
    width:100%;
    height:100%;
    object-fit:cover;
    border-radius:10px;
    border:1px solid var(--line);
    display:block;
}

.existing-file input{
    display:none;
}

.file-delete{
    position:absolute;
    top:7px;
    right:7px;
    z-index:2;
    width:26px;
    height:26px;
    padding:0;
    border:0;
    border-radius:50%;
    background:rgba(0, 0, 0, 0.65);
    color:#fff;
    font-size:18px;
    line-height:26px;
    text-align:center;
    cursor:pointer;
}

.file-delete:hover{
    background:#d9534f;
}

.existing-file:has(input:checked) img{
    opacity:0.35;
}

.existing-file:has(input:checked) .file-delete{
    background:#d9534f;
}

/* 사진 추가 style */
.new-file-list{
    display:flex;
    gap:14px;
    flex-wrap:wrap;
    margin-bottom:12px;
}

.new-file{
    position:relative;
    width:150px;
    height:150px;
}

.new-file img{
    width:100%;
    height:100%;
    object-fit:cover;
    border-radius:10px;
    border:1px solid var(--line);
    display:block;
}

.new-file-delete{
    position:absolute;
    top:7px;
    right:7px;
    width:26px;
    height:26px;
    padding:0;
    border:0;
    border-radius:50%;
    background:rgba(0, 0, 0, 0.65);
    color:#fff;
    font-size:18px;
    line-height:26px;
    cursor:pointer;
}

.new-file-delete:hover{
    background:#d9534f;
}

/* 공지 체크 칸 (관리자만) */
.notice-pick{display:flex;gap:10px;align-items:flex-start;border:1.5px solid #bfe4dc;background:var(--mint-soft);
    border-radius:var(--r-sm);padding:12px 14px;cursor:pointer}
.notice-pick input{margin-top:3px}
.notice-pick b{font-size:14px}
.notice-pick small{display:block;margin-top:3px;font-size:12px;color:#5a8a80;line-height:1.6}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">커뮤니티 &nbsp;›&nbsp; 
    <b><%= isReview ? "이용 후기 작성" : (isEdit ? "글 고치기" : "글 쓰기") %></b></div>
    <h1><%= isReview ? "이용 후기 작성" : (isEdit ? "글 고치기" : "글 쓰기") %></h1>
    <p><%= isReview
            ? "대여하신 복지용구의 이용 경험을 남겨 주세요."
            : "겪어 보신 것을 나눠 주시면 같은 상황의 다른 분들에게 큰 도움이 됩니다." %>
   </p>
  </div>
</section>

<main>
  <div class="tipbox">
     <% if (isReview) { %>
        대여하신 복지용구를 직접 사용한 경험과 만족도를 남겨 주세요.
    <% } else { %>
        상황 태그를 붙여 주시면 같은 상황을 겪는 분들이 이 글을 찾을 수 있고,
        그 상황의 돌보미와 복지용구로도 이어집니다.
    <% } %>
  </div>

<form method="post" enctype="multipart/form-data" action="<%=request.getContextPath()%>/community/boardProc.jsp">
  <% if (isEdit) { %><input type="hidden" name="board_no" value="<%=escapeHtml(boardNo)%>"><% } %>

	<% if (isReview) { %>
		    <!-- 후기 작성 -->
		    <input type="hidden" name="category" value="REVIEW">
		    <input type="hidden" name="rental_no" value="<%=rentalNo%>">
	    	<div class="form-sec">
	        	<h2>만족도<span class="req">*</span></h2>
	        	<div class="seg">
	            	<% for (int i = 1; i <= 5; i++) { %>
	                	<label>
	                    	<input type="radio" name="satisfaction" value="<%=i%>" <%= i == satisfaction ? "checked" : "" %>>
	                    	<span><%=i%>점</span>
	                	</label>
	            	<% } %>
	        	</div>
	    	</div>
	<% } else { %>
    		<!-- 기존 일반 게시글 작성 -->
    		<div class="form-sec">
        		<h2>어떤 글인가요<span class="req">*</span></h2>
        		<div class="seg">
            		<% for (BoardCategoryBean cbean : categoryList) { %>
                			<label>
	                    		<input type="radio" name="category" value="<%=escapeHtml(cbean.getCategory())%>" <%=cbean.getCategory().equals(cat) ? "checked" : ""%>>
	                    		<span><%=escapeHtml(cbean.getCatName())%></span>
                			</label>
            		<% } %>
        		</div>
    		</div>
<%-- 공지 — 관리자에게만 보인다. 체크하면 분류가 정보로 정해지고, 다른 분류를 누르면 체크가 풀린다 (아래 스크립트). 서버(boardProc)도 관리자만 인정한다 --%>
<% if ("ADMIN".equals(typeKey)) { %>
    		<div class="form-sec">
        		<h2><%= pageTxt.text("community.write.notice.title") %></h2>
        		<label class="notice-pick">
            		<input type="checkbox" name="notice" id="noticeCk" value="Y" <%= isNotice ? "checked" : "" %>>
            		<span><b><%= pageTxt.text("community.write.notice.label") %></b>
            		<small><%= pageTxt.text("community.write.notice.desc") %></small></span>
        		</label>
    		</div>
<% } %>
	<% } %>

  <div class="form-sec">
    <h2><%= isReview ? "후기 제목" : "제목" %><span class="req">*</span></h2>
    <div class="field">
      <input type="text" name="title" maxlength="100" id="ti" value="<%=escapeHtml(boardTitle)%>"
             placeholder="<%= isReview ? "예 : 직접 사용해 보니 이동할 때 편리했어요" : "예 : 치매 초기 아버지, 처음 한 달에 알아 두면 좋은 것들" %>" required>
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
      			<input type="checkbox" name="tag" value="<%=escapeHtml(tag.getTagCode())%>"  
      				<%=selectedTags.contains(tag.getTagCode()) ? "checked" : ""%>>
      			<span><%=escapeHtml(tag.getTagName())%></span>
      		</label>
      <%} %>
    </div>
  </div>
	
  <div class="form-sec">
    <h2><%= isReview ? "후기 내용" : "내용" %><span class="req">*</span></h2>
    <div class="field">
      <textarea name="content" id="ct" placeholder="<%= isReview ? "복지용구를 사용하면서 좋았던 점이나 아쉬웠던 점을 적어 주세요." : "어떤 일이 있었는지, 어떻게 하셨는지 적어 주세요."%>" required><%=escapeHtml(boardContent)%></textarea>
      <div class="cnt2"><span id="cc">0</span>자</div>
    </div>
  </div>

  <div class="form-sec">
    <h2>사진</h2>
    <%if(isEdit && !boardFiles.isEmpty()){ %>
    		<div class="existing-files">
    			<p class="sh">현재 등록된 사진입니다.</p>
				<div class="existing-file-list">    			
	    			<%for(UploadFileBean fileBean : boardFiles){ %>
	    				<div class="existing-file">
	    					<img src="<%=request.getContextPath()%>/community/boardImage.jsp?file_no=<%=fileBean.getFileNo()%>"
		    					alt="<%=escapeHtml(fileBean.getOriginName())%>">
		    				<input type="checkbox" name="delete_file" value="<%=fileBean.getFileNo()%>">
		    				<button type="button" class="file-delete" onclick="removeBoardImage(this)">x</button>
    					</div>
    				<%}%>
    			</div>
    		</div>
    <%}%>
    
    	<div class="file-box">
    		<div style="display: flex; flex-direction: column; gap:10px; align-items: center;">
    			<div class="new-file-list" id="newFileList"></div>
    			<input type="file" name="upfile1" id="upfile1" accept="image/*" hidden>
				<input type="file" name="upfile2" id="upfile2" accept="image/*" hidden>
				<input type="file" name="upfile3" id="upfile3" accept="image/*" hidden>
				
				<button type="button" class="btn btn-ghost" id="addPhotoBtn">+ 사진 추가</button>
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
/* 공지 체크 (관리자) — 체크하면 분류가 "정보" 로 정해지고, 질문·겪은 이야기·물품 후기를 누르면 체크가 풀린다.
   서버(boardProc.jsp)도 공지면 분류를 정보로 정한다 */
(function(){
  var ck = document.getElementById('noticeCk');
  if (!ck) return;
  var radios = document.querySelectorAll('input[name=category]');
  ck.addEventListener('change', function(){
    if (!ck.checked) return;
    radios.forEach(function(r){ if (r.value === 'INFO') r.checked = true; });
  });
  radios.forEach(function(r){
    r.addEventListener('change', function(){
      if (r.checked && r.value !== 'INFO') ck.checked = false;
    });
  });
})();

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

/* x를 눌렀을 때 바로 화면에서 사라짐 */
function removeBoardImage(button) {
    var fileBox = button.closest('.existing-file');
    var checkbox = fileBox.querySelector('input[name="delete_file"]');

    checkbox.checked = true;
    fileBox.style.display = 'none';
}

/* 사진은 최대 3장까지만 */
/* 현재 남아 있는 기존 사진 수 */
function getExistingFileCount() {
    var count = 0;

    document.querySelectorAll('.existing-file').forEach(function(box) {
        var checkbox = box.querySelector('input[name="delete_file"]');

        if (!checkbox.checked) {
            count++;
        }
    });

    return count;
}

/* 현재 선택한 새 사진 수 */
function getNewFileCount() {
    var count = 0;

    for (var i = 1; i <= 3; i++) {
        var input = document.getElementById('upfile' + i);

        if (input.dataset.accepted === 'true' && input.files.length > 0) {
            count++;
        }
    }

    return count;
}

/* 비어 있는 파일 input 찾기 */
function getEmptyFileInput() {
    for (var i = 1; i <= 3; i++) {
        var input = document.getElementById('upfile' + i);

        if (input.dataset.accepted !== 'true' || input.files.length === 0) {
            return input;
        }
    }

    return null;
}

/* 사진 추가 버튼 */
document.getElementById('addPhotoBtn').addEventListener('click', function() {

    var totalCount = getExistingFileCount() + getNewFileCount();

    if (totalCount >= 3) {
        alert('사진은 최대 3장까지 등록할 수 있습니다.');
        return;
    }

    var input = getEmptyFileInput();

    if (input != null) {
        input.click();
    }
});

/* 새 사진 선택 */
for (let i = 1; i <= 3; i++) {

    document.getElementById('upfile' + i).addEventListener('change', function() {

        var input = this;
        // 이전 선택 및 미리보기를 먼저 초기화해 거부된 파일이 개수에 남지 않도록 한다.
        input.dataset.accepted = 'false';
        document.querySelectorAll('#newFileList .new-file').forEach(function(box) {
            if (box.dataset.inputId === input.id) box.remove();
        });
        if (input.files.length === 0) return;
        var file = this.files[0];
        var allowed = /\.(jpe?g|png|gif|webp)$/i.test(file.name);
        if (!allowed || !file.type.startsWith('image/')) {
            alert('JPG, PNG, GIF, WEBP 이미지 파일만 선택할 수 있습니다.');
            input.value = '';
            return;
        }
        if (file.size > 5 * 1024 * 1024) {
            alert('사진은 한 장에 5MB까지 등록할 수 있습니다.');
            input.value = '';
            return;
        }
        var totalBytes = file.size;
        for (var j = 1; j <= 3; j++) {
            if (j === i) continue;
            var other = document.getElementById('upfile' + j);
            if (other.dataset.accepted === 'true' && other.files.length) totalBytes += other.files[0].size;
        }
        if (totalBytes > 15 * 1024 * 1024) {
            alert('새 사진의 총 용량은 15MB를 넘을 수 없습니다.');
            input.value = '';
            return;
        }

        /*
         * 파일을 선택한 현재 input도 이미 신규 사진 개수에 포함되므로
         * 선택 직후 전체 개수를 다시 확인
         */
        if (getExistingFileCount() + getNewFileCount() >= 3) {
            alert('사진은 최대 3장까지 등록할 수 있습니다.');
            input.value = '';
            return;
        }

        input.dataset.accepted = 'true';
        var reader = new FileReader();

        reader.onload = function(e) {

            var box = document.createElement('div');
            box.className = 'new-file';
            box.dataset.inputId = input.id;

            var img = document.createElement('img');
            img.src = e.target.result;
            img.alt = '새 사진';

            var deleteButton = document.createElement('button');
            deleteButton.type = 'button';
            deleteButton.className = 'new-file-delete';
            deleteButton.textContent = '×';

            deleteButton.addEventListener('click', function() {
                input.value = '';
                input.dataset.accepted = 'false';
                box.remove();
            });

            box.appendChild(img);
            box.appendChild(deleteButton);

            document.getElementById('newFileList').appendChild(box);
        };

        reader.readAsDataURL(file);
    });
}
</script>

<%@ include file="/inc/bottom.jsp" %>