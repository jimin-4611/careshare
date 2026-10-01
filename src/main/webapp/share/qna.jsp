<%@ page contentType="text/html; charset=UTF-8" %>

<%
request.setAttribute("menu", "share");
request.setAttribute("title", "질문하기");

if (session.getAttribute("idKey") == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

String agencyNo = request.getParameter("agency_no");

if (agencyNo == null || agencyNo.trim().equals("")) {
	response.sendRedirect(request.getContextPath() + "/share/search.jsp");
	return;
}

%>

<%@ include file="/inc/top.jsp" %>


<section class="page-head">
	<div class="page-head-inner">
		<div class="crumb">
			용품 찾기 &nbsp;›&nbsp; <b>질문하기</b>
		</div>
		<h1>질문하기</h1>
		<p>궁금한 내용을 작성해 주세요.</p>
	</div>
</section>

<main class="wrap">

	<form method="post"
      action="<%=request.getContextPath()%>/community/boardProc.jsp"
      enctype="multipart/form-data">

		<input type="hidden" name="act" value="insert">
		<input type="hidden" name="category" value="QNA">
		<input type="hidden" name="agency_no" value="<%=agencyNo%>">

		<div class="form-sec">
			<h2>제목<span class="req">*</span></h2>

			<div class="field">
				<input type="text"
					   name="title"
					   id="qna-title"
					   maxlength="100"
					   placeholder="질문 제목을 입력해 주세요."
					   required>
			</div>
		</div>

		<div class="form-sec">
			<h2>내용<span class="req">*</span></h2>

			<div class="field">
				<textarea name="content"
						  id="qna-content"
						  placeholder="궁금한 내용을 입력해 주세요."
						  required></textarea>
			</div>
		</div>

		<div style="display:flex; justify-content:flex-end; gap:8px;">
			<button type="button"
					class="btn btn-ghost"
					onclick="history.back();">
				취소
			</button>

			<button type="submit"
					class="btn btn-primary">
				질문 등록
			</button>
		</div>

	</form>

</main>

<%@ include file="/inc/bottom.jsp" %>
