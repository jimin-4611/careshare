<%@page import="careshare.common.UploadFileBean"%>
<%@page import="java.io.File"%>
<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="com.oreilly.servlet.MultipartRequest" %>
<%@ page import="com.oreilly.servlet.multipart.DefaultFileRenamePolicy" %>
<%@ page import="careshare.community.BoardBean" %>
<%@ page import="careshare.community.BoardMgr" %>
<%@ page import="careshare.common.UploadPath" %>

<%
	String idKey = (String)session.getAttribute("idKey");
	String typeKey = (String)session.getAttribute("typeKey");
	String guKey = (String)session.getAttribute("guKey");
	
	if (idKey == null) {
		response.sendRedirect(request.getContextPath() + "/member/login.jsp");
		return;
	}
	
	/* 게시글 작성은 이용자만 가능 */
	if (!"USER".equals(typeKey)) {
		response.sendRedirect(request.getContextPath() + "/community/list.jsp");
		return;
	}
	
	String boardDir = UploadPath.BOARD;
	
	File boardFolder = new File(boardDir);

	if (!boardFolder.exists()) {
	    boardFolder.mkdirs();
	}
	
	MultipartRequest multi = new MultipartRequest(
		request,
		boardDir,
		UploadPath.MAX_SIZE * 3,
		"UTF-8",
		new DefaultFileRenamePolicy()
	);
	
	String act = multi.getParameter("act");
	String category = multi.getParameter("category");
	String title = multi.getParameter("title");
	String content = multi.getParameter("content");
	String[] tagCodes = multi.getParameterValues("tag");
	String agencyNoStr = multi.getParameter("agency_no");
	
	/* 현재는 신규 등록만 처리 */
	if (!"insert".equals(act)) {
		response.sendRedirect(request.getContextPath() + "/community/list.jsp");
		return;
	}
	
	/* 필수값 검증 */
	if (category == null || title == null || "".equals(title.trim())
			|| content == null || "".equals(content.trim())) {
		response.sendRedirect(request.getContextPath() + "/community/write.jsp");
		return;
	}
	
	/* 허용된 게시판 분류인지 확인 */
	if (!"QNA".equals(category)
			&& !"STORY".equals(category)
			&& !"INFO".equals(category)
			&& !"REVIEW".equals(category)) {
		response.sendRedirect(request.getContextPath() + "/community/write.jsp");
		return;
	}
	
	/* 상황 태그는 최대 3개 */
	if (tagCodes != null && tagCodes.length > 3) {
		response.sendRedirect(request.getContextPath() + "/community/write.jsp");
		return;
	}
	
	BoardBean bean = new BoardBean();
	bean.setMemberId(idKey);
	bean.setCategory(category);
	bean.setTitle(title.trim());
	bean.setContent(content.trim());
	bean.setGu(guKey);
	
	if ("QNA".equals(category) && agencyNoStr != null && !"".equals(agencyNoStr)) {
		bean.setAgencyNo(Integer.parseInt(agencyNoStr));
	}
	
	BoardMgr mgr = new BoardMgr();
	
	mgr.insertBoard(bean);
	
	if (bean.getBoardNo() > 0 && tagCodes != null) {
		mgr.insertBoardTags(bean.getBoardNo(), tagCodes);
	}
	
	/* 게시글 사진 처리 */
	if (bean.getBoardNo() > 0) {

	    for (int i = 1; i <= 3; i++) {

	        String fieldName = "upfile" + i;

	        String originName = multi.getOriginalFileName(fieldName);
	        String saveName = multi.getFilesystemName(fieldName);

	        /* 선택하지 않은 파일은 건너뜀 */
	        if (saveName == null) {
	            continue;
	        }
	        
	        File uploadedFile = new File(boardDir, saveName);

	        String renamedName = UploadPath.savedName(originName);
	        File renamedFile = new File(boardDir, renamedName);

	        if (uploadedFile.renameTo(renamedFile)) {
	            saveName = renamedName;
	        }

	        File savedFile = new File(boardDir, saveName);

	        UploadFileBean fileBean = new UploadFileBean();

	        fileBean.setTargetNo(bean.getBoardNo());
	        fileBean.setOriginName(originName);
	        fileBean.setSavedName(saveName);
	        fileBean.setFileSize((int) savedFile.length());

	        mgr.insertBoardFile(fileBean);
	    }
	}
	
	response.sendRedirect(request.getContextPath() + "/community/list.jsp");
%>