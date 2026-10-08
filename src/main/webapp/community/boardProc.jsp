<%@page import="careshare.share.RentalBean"%>
<%@page import="careshare.share.RentalMgr"%>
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
<%@ page import="careshare.share.AgencyBean" %>
<%@ page import="careshare.share.AgencyMgr" %>

<%
	String idKey = (String)session.getAttribute("idKey");
	String typeKey = (String)session.getAttribute("typeKey");
	String guKey = (String)session.getAttribute("guKey");
	
	if (idKey == null) {
		response.sendRedirect(request.getContextPath() + "/member/login.jsp");
		return;
	}
	
	/* 게시글 작성은 이용자·돌보미·관리자만 가능 (관리자는 공지를 올린다)
	   10월 6일 병합 충돌 정리 (팀장) — 돌보미 허용(HEAD)과 관리자 공지(지민)를 함께 살림 */
	   if (!"USER".equals(typeKey) && !"CAREGIVER".equals(typeKey) && !"ADMIN".equals(typeKey)) {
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
	
	/* 이용 후기 */
	String rentalNoStr = multi.getParameter("rental_no");
	String satisfactionStr = multi.getParameter("satisfaction");
	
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
	        
	        /* 게시글에 등록된 사진 전체 삭제 */
	        Vector<UploadFileBean> boardFiles = mgr.getBoardFiles(no);

	        for (int i = 0; i < boardFiles.size(); i++) {

	            UploadFileBean fileBean = boardFiles.get(i);

	            File file = new File(boardDir, fileBean.getSavedName());

	            /* DB 파일 정보 삭제 */
	            mgr.deleteBoardFile(fileBean.getFileNo(), no, idKey);

	            /* 실제 저장 파일 삭제 */
	            if (file.exists() && file.isFile()) {
	                file.delete();
	            }
	        }
	        
	        /* 게시글에 등록된 상황 태그 연결 삭제 */
	        mgr.deleteBoardTags(no);

	        /* 게시글 삭제 */ 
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
	
	/* 이용 후기 검증 */
	int rentalNo = 0;
	int satisfaction = 0;
	boolean isReview = rentalNoStr != null && !"".equals(rentalNoStr.trim());

	if (isReview) {
	    try {
	        rentalNo = Integer.parseInt(rentalNoStr);
	        satisfaction = Integer.parseInt(satisfactionStr);

	        // 만족도는 1~5점만 허용
	        if (satisfaction < 1 || satisfaction > 5) {
	            throw new NumberFormatException();
	        }

	        RentalMgr rentalMgr = new RentalMgr();
	        RentalBean rental = rentalMgr.getRental(rentalNo);

	        // 본인의 반납 완료 대여 건인지 확인
	        if (rental == null
	                || !idKey.equals(rental.getMemberId())
	                || !"RETURNED".equals(rental.getStatus())) {
	%>
	<script>
	    alert("후기를 작성할 수 없는 대여 건입니다.");
	    history.back();
	</script>
	<%
	            return;
	        }
	        
	     // 신규 작성 시 이미 작성된 후기가 있는지 확인
	        if ("insert".equals(act) && mgr.existsReview(rentalNo)) {
	        %>
	        <script>
	            alert("후기를 작성하실 수 없습니다.");
	            history.back();
	        </script>
	        <%
	            return;
	        }

	        // 후기 분류는 서버에서도 REVIEW로 강제
	        category = "REVIEW";

	    } catch (Exception e) {
	%>
	<script>
	    alert("잘못된 후기 정보입니다.");
	    history.back();
	</script>
	<%
	        return;
	    }
	}
	
	/* 상황 태그는 최대 3개 */
	if (tagCodes != null && tagCodes.length > 3) {
		response.sendRedirect(request.getContextPath() + "/community/write.jsp");
		return;
	}
	
	/* 공지 — 관리자만, 후기가 아닐 때만. 서버에서 한 번 더 본다 (화면의 체크는 건너뛸 수 있다).
	   공지는 정보 분류로 올린다 (질문은 답변을 채택하면 해결됨으로 바뀌어 공지가 풀린다) */
	boolean notice = "ADMIN".equals(typeKey) && !isReview && "Y".equals(multi.getParameter("notice"));
	if (notice) category = "INFO";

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
	        
	     	// 후기 수정인 경우 대여번호와 만족도 저장
	        if (isReview) {
	            updateBean.setRentalNo(rentalNo);
	            updateBean.setSatisfaction(satisfaction);
	        }


	        mgr.updateBoard(updateBean);

	        /* 관리자는 공지 체크에 따라 공지로 올리거나 내린다 */
	        if ("ADMIN".equals(typeKey)) mgr.setNotice(no, idKey, notice);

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
	
	 int agencyNo = 0;
	 AgencyMgr agencyMgr = new AgencyMgr();
	
	/* 후기인 경우 대여번호와 만족도 저장 */
	if(isReview){
		bean.setRentalNo(rentalNo);
		bean.setSatisfaction(satisfaction);
	}
	
	// 질문(QNA)은 일반 커뮤니티 질문과 기관 질문을 모두 허용
	// agency_no가 있으면 기관 질문, 없으면 일반 커뮤니티 질문
	if ("QNA".equals(category) && agencyNoStr != null && !"".equals(agencyNoStr.trim())) {
	    try {
	        agencyNo = Integer.parseInt(agencyNoStr);
	    } catch (NumberFormatException e) {
	        response.sendRedirect(request.getContextPath() + "/share/search.jsp");
	        return;
	    }

	    AgencyBean agency = agencyMgr.getAgency(agencyNo);

	    if (agency == null) {
	        response.sendRedirect(request.getContextPath() + "/share/search.jsp");
	        return;
	    }
	}
	
	bean.setAgencyNo(agencyNo);
	
	mgr.insertBoard(bean);

	/* 공지로 올린다 — 목록 맨 위에 고정된다 */
	if (notice && bean.getBoardNo() > 0) mgr.setNotice(bean.getBoardNo(), idKey, true);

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
