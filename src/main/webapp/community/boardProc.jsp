<%@page import="careshare.community.BoardCategoryBean"%>
<%@page import="java.util.Vector"%>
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
	String boardNo = multi.getParameter("board_no");
	String category = multi.getParameter("category");
	String title = multi.getParameter("title");
	String content = multi.getParameter("content");
	String[] tagCodes = multi.getParameterValues("tag");
	String agencyNoStr = multi.getParameter("agency_no");
	String[] deleteFiles = multi.getParameterValues("delete_file");
	
	if (!"insert".equals(act) && !"update".equals(act) && !"delete".equals(act)) {
		response.sendRedirect(request.getContextPath() + "/community/list.jsp");
		return;
	}
	
	BoardMgr mgr = new BoardMgr();
	
	/* 게시글 삭제 */
	if ("delete".equals(act)) {
	    if (boardNo == null || "".equals(boardNo.trim())) {
	        response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	        return;
	    }

	    try {
	        int no = Integer.parseInt(boardNo);

	        /* 본인 게시글인지 확인 */
	        BoardBean oldBean = mgr.getMyBoard(no, idKey);

	        if (oldBean == null) {
	            response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	            return;
	        }

	        mgr.deleteBoard(no, idKey);

	        response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	        return;

	    } catch (NumberFormatException e) {
	        response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	        return;
	    }
	}
	
	/* 필수값 검증 */
	if (category == null || title == null || "".equals(title.trim()) || content == null || "".equals(content.trim())) {
		response.sendRedirect(request.getContextPath() + "/community/write.jsp");
		return;
	}
	
	/* 상황 태그는 최대 3개 */
	if (tagCodes != null && tagCodes.length > 3) {
		response.sendRedirect(request.getContextPath() + "/community/write.jsp");
		return;
	}
	
	/* 사용 가능한 게시판 분류인지 확인 */
	boolean validCategory = false;
	Vector<BoardCategoryBean> categoryList = mgr.getCategoryList();
	
	for(BoardCategoryBean cbean : categoryList){
		if(cbean.getCategory().equals(category)){
			validCategory = true;
			break;
		}
	}
	
	if(!validCategory){
		response.sendRedirect(request.getContextPath() + "/community/write.jsp");
		return;
	}
	
	/* 게시글 수정 */
	if ("update".equals(act)) {
	    if (boardNo == null || "".equals(boardNo.trim())) {
	        response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	        return;
	    }

	    try {
	        int no = Integer.parseInt(boardNo);

	        /* 본인 게시글인지 확인 */
	        BoardBean oldBean = mgr.getMyBoard(no, idKey);

	        if (oldBean == null) {
	            response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	            return;
	        }

	        BoardBean updateBean = new BoardBean();
	        updateBean.setBoardNo(no);
	        updateBean.setMemberId(idKey);
	        updateBean.setCategory(category);
	        updateBean.setTitle(title.trim());
	        updateBean.setContent(content.trim());
	        updateBean.setGu(guKey);

	        mgr.updateBoard(updateBean);
	        
	        /* 기존 태그 연결 삭제 */
	        mgr.deleteBoardTags(no);

	        /* 현재 선택한 태그 다시 등록 */
	        if (tagCodes != null) {
	            mgr.insertBoardTags(no, tagCodes);
	        }
	        
	        /* 선택한 기존 게시글 사진 삭제 */
	        if (deleteFiles != null) {

	            for (int i = 0; i < deleteFiles.length; i++) {

	                try {
	                    int fileNo = Integer.parseInt(deleteFiles[i]);

	                    UploadFileBean fileBean = mgr.getBoardFile(fileNo);

	                    /* 현재 게시글에 등록된 사진인지 다시 확인 */
	                    if (fileBean != null && fileBean.getTargetNo() == no) {

	                        File file = new File(boardDir, fileBean.getSavedName());

	                        /* DB 파일 정보 삭제 */
	                        mgr.deleteBoardFile(fileNo, no, idKey);

	                        /* 실제 저장 파일 삭제 */
	                        if (file.exists() && file.isFile()) {
	                            file.delete();
	                        }
	                    }

	                } catch (NumberFormatException e) {
	                    /* 잘못된 파일 번호는 무시 */
	                }
	            }
	        }
	        
	        /* 삭제 후 남아 있는 게시글 사진 수 */
	        int currentFileCount = mgr.getBoardFiles(no).size();

	        /* 수정하면서 새로 선택한 사진 처리 */
	        for (int i = 1; i <= 3; i++) {

	            String fieldName = "upfile" + i;

	            String originName = multi.getOriginalFileName(fieldName);
	            String saveName = multi.getFilesystemName(fieldName);

	            /* 새로 선택하지 않은 파일 */
	            if (saveName == null) {
	                continue;
	            }

	            File uploadedFile = new File(boardDir, saveName);

	            /* 기존 사진과 합쳐 최대 3장 */
	            if (currentFileCount >= 3) {
	                if (uploadedFile.exists() && uploadedFile.isFile()) {
	                    uploadedFile.delete();
	                }
	                continue;
	            }

	            String renamedName = UploadPath.savedName(originName);
	            File renamedFile = new File(boardDir, renamedName);

	            if (uploadedFile.renameTo(renamedFile)) {
	                saveName = renamedName;
	            }

	            File savedFile = new File(boardDir, saveName);

	            UploadFileBean fileBean = new UploadFileBean();

	            fileBean.setTargetNo(no);
	            fileBean.setOriginName(originName);
	            fileBean.setSavedName(saveName);
	            fileBean.setFileSize((int) savedFile.length());

	            mgr.insertBoardFile(fileBean);

	            currentFileCount++;
	        }

	        response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	        return;

	    } catch (NumberFormatException e) {
	        response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	        return;
	    }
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