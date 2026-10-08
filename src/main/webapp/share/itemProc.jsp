<%@page import="java.net.URLEncoder"%>
<%@page import="java.io.FileOutputStream"%>
<%@page import="java.io.FileInputStream"%>
<%@page import="careshare.common.UploadFileBean"%>
<%@page import="com.oreilly.servlet.multipart.DefaultFileRenamePolicy"%>
<%@page import="com.oreilly.servlet.MultipartRequest"%>
<%@page import="java.io.File"%>
<%@page import="careshare.common.UploadPath"%>
<%@ page contentType="text/html; charset=UTF-8"%>
<%@ page import="careshare.share.ItemBean" %>
<%@ page import="careshare.share.ItemMgr" %>
<%@ page import="careshare.share.ProductBean" %>
<%@ page import="careshare.share.ProductMgr" %>
<%@ page import="careshare.share.AgencyBean" %>
<%@ page import="careshare.share.AgencyMgr" %>
<%@ page import="careshare.share.RentalMgr" %>
<%@ page import="javax.imageio.ImageIO" %>
<%@ page import="javax.imageio.ImageReader" %>
<%@ page import="javax.imageio.stream.ImageInputStream" %>
<%@ page import="java.util.Iterator" %>

<%
/* 로그인 및 기관 회원 확인 */
String memberId = (String) session.getAttribute("idKey");
String memberType = (String) session.getAttribute("typeKey");

if (memberId == null || !"AGENCY".equals(memberType)) {
    response.sendRedirect(request.getContextPath() + "/member/login.jsp");
    return;
}

ItemMgr imgr = new ItemMgr();
ProductMgr pmgr = new ProductMgr();

int agencyNo = pmgr.getAgencyNo(memberId);

if (agencyNo <= 0) {
    response.sendRedirect(
        request.getContextPath() + "/share/itemList.jsp"
    );
    return;
}

// 승인된 기관만 실물 등록·수정 가능하도록 확인 (10월2일21시수정)
AgencyBean agency = new AgencyMgr().getAgency(agencyNo);

if (agency == null || !"APPROVED".equals(agency.getApproveStatus())) {
    response.sendRedirect(
        request.getContextPath() + "/share/itemList.jsp"
    );
    return;
}


/* 수리 및 소독 완료 처리 */
String act = request.getParameter("act");

if ("repairComplete".equals(act)) {

    String itemNoStr = request.getParameter("item_no");
    String productNoStr = request.getParameter("product_no");
    String cleanDate = request.getParameter("clean_date");

    /* 수리·소독 완료 시 소독일 필수 */
    if (cleanDate == null || cleanDate.trim().isEmpty()) {
        response.sendRedirect(request.getContextPath() + "/share/itemList.jsp?product_no=" + productNoStr);
        return;
    }
    
    try {
        int itemNo = Integer.parseInt(itemNoStr);
        int productNo = Integer.parseInt(productNoStr);

        /* 현재 로그인한 기관의 제품인지 확인 */
        ProductBean product = pmgr.getProduct(productNo);

        if (agencyNo > 0
                && product != null
                && product.getAgencyNo() == agencyNo) {

            ItemBean item = imgr.getItem(itemNo);

            /* 해당 제품에 속한 실물이며 현재 수리 중인 경우만 처리 */
            if (item != null && item.getProductNo() == productNo && "REPAIR".equals(item.getStatus())) {
                imgr.completeRepair(itemNo, cleanDate);
            }
        }

    } catch (Exception e) {
        /* 잘못된 요청값은 처리하지 않음 */
    }

    response.sendRedirect(
        request.getContextPath()
        + "/share/itemList.jsp?product_no="
        + productNoStr
    );
    return;
}

/* 파일 업로드 폴더 */
String itemDir = UploadPath.ITEM;

File itemFolder = new File(itemDir);

if (!itemFolder.exists()) {
    itemFolder.mkdirs();
}

/* multipart 요청 처리 */
MultipartRequest multi = null;

try {
    multi = new MultipartRequest(
        request,
        itemDir,
        UploadPath.MAX_SIZE,
        "UTF-8",
        new DefaultFileRenamePolicy()
    );
} catch (Exception e) {
    e.printStackTrace();

    response.sendRedirect(
        request.getContextPath() + "/share/itemList.jsp"
    );
    return;
}

/* 전달값 */
String itemNoStr = multi.getParameter("item_no");
String productNoStr = multi.getParameter("product_no");
String quantityStr = multi.getParameter("quantity");
String grade = multi.getParameter("grade");
String status = multi.getParameter("status");
String lastCleanDate = multi.getParameter("last_clean_date");

/* 물품 관리 화면에서 사용자가 보고 있던 위치 */
String nowPage = multi.getParameter("nowPage");
String category = multi.getParameter("category");

if (nowPage == null || nowPage.trim().isEmpty()) {
    nowPage = "1";
}

if (category == null) {
    category = "";
}

/* 업로드한 실물 사진 */
String photoOrigin = multi.getOriginalFileName("photo");
String photoSaved = multi.getFilesystemName("photo");

/* 처리 실패 시 삭제할 신규 업로드 이미지 */
File pendingPhoto = photoSaved != null ? new File(itemDir, photoSaved) : null;

if (photoSaved != null) {
    File uploadedFile = new File(itemDir, photoSaved);

    String renamedName = UploadPath.savedName(photoOrigin);
    File renamedFile = new File(itemDir, renamedName);

    if (uploadedFile.renameTo(renamedFile)) {
        photoSaved = renamedName;
        pendingPhoto = renamedFile;
    } else {
        uploadedFile.delete();

        out.println("<script>");
        out.println("alert('이미지 저장에 실패했습니다. 다시 시도해 주세요.');");
        out.println("history.back();");
        out.println("</script>");
        return;
    }
}

/* 실물 사진 업로드 시 JPG, JPEG, PNG 형식만 허용 */
if (photoSaved != null) {
    File uploadedFile = new File(itemDir, photoSaved);

    String extension = "";
    int dotIndex = photoOrigin != null ? photoOrigin.lastIndexOf('.') : -1;

    if (dotIndex >= 0) {
        extension = photoOrigin.substring(dotIndex + 1)
                .toLowerCase(java.util.Locale.ROOT);
    }

    boolean validImage = false;

    /* 확장자 및 실제 이미지 형식 검사 */
    if ("jpg".equals(extension) || "jpeg".equals(extension) || "png".equals(extension)) {
        try (ImageInputStream imageStream = ImageIO.createImageInputStream(uploadedFile)) {
            if (imageStream != null) {
                Iterator<ImageReader> readers = ImageIO.getImageReaders(imageStream);

                if (readers.hasNext()) {
                    ImageReader reader = readers.next();

                    try {
                        String format = reader.getFormatName();

                        validImage = ("jpg".equals(extension) || "jpeg".equals(extension))
                                ? "JPEG".equalsIgnoreCase(format)
                                : "PNG".equalsIgnoreCase(format);
                    } finally {
                        reader.dispose();
                    }
                }
            }
        } catch (Exception e) {
            validImage = false;
        }
    }

    /* 허용되지 않은 파일 삭제 및 경고 메시지 표시 */
    if (!validImage) {
        uploadedFile.delete();

        out.println("<script>");
        out.println("alert('JPG, JPEG, PNG 형식의 이미지만 업로드할 수 있습니다.');");
        out.println("history.back();");
        out.println("</script>");
        return;
    }
}

/* 제품 번호 확인 */
int productNo = 0;

try {
    productNo = Integer.parseInt(productNoStr);
} catch (Exception e) {
    response.sendRedirect(
        request.getContextPath() + "/share/itemList.jsp"
    );
    if (pendingPhoto != null && pendingPhoto.exists()) {
        pendingPhoto.delete();
    }
    return;
}

/* 실제 존재하는 제품인지 확인 */
ProductBean product = pmgr.getProduct(productNo);

if (product == null || product.getAgencyNo() != agencyNo) {
    response.sendRedirect(
        request.getContextPath() + "/share/itemList.jsp"
    );
    if (pendingPhoto != null && pendingPhoto.exists()) {
        pendingPhoto.delete();
    }
    return;
}

/* 상태 등급 검사 */
if (!"H".equals(grade)
        && !"M".equals(grade)
        && !"L".equals(grade)) {

    response.sendRedirect(
        request.getContextPath()
        + "/share/itemForm.jsp?product_no="
        + productNo
    );
    if (pendingPhoto != null && pendingPhoto.exists()) {
        pendingPhoto.delete();
    }
    return;
}

/* 빈 소독일은 null 처리 */
if (lastCleanDate != null
        && lastCleanDate.trim().equals("")) {
    lastCleanDate = null;
}


/* ═══════════════════════════════════════
   수정
   ═══════════════════════════════════════ */

if (itemNoStr != null && !itemNoStr.trim().equals("")) {

    int itemNo = 0;

    try {
        itemNo = Integer.parseInt(itemNoStr);
    } catch (NumberFormatException e) {
    	response.sendRedirect(request.getContextPath() + "/share/itemList.jsp?product_no="
    			+ productNo
    			+"&nowPage="
    			+ nowPage
    			+ "&category="
    			+ URLEncoder.encode(category, "UTF-8")
    		);
        if (pendingPhoto != null && pendingPhoto.exists()) {
            pendingPhoto.delete();
        }
        return;
    }

    ItemBean oldItem = imgr.getItem(itemNo);

    /* 존재하지 않거나 다른 제품의 실물인 경우 */
    if (oldItem == null
            || oldItem.getProductNo() != productNo) {

    	response.sendRedirect(request.getContextPath() + "/share/itemList.jsp?product_no="
    			+ productNo
    			+"&nowPage="
    			+ nowPage
    			+ "&category="
    			+ URLEncoder.encode(category, "UTF-8")
    		);
        if (pendingPhoto != null && pendingPhoto.exists()) {
            pendingPhoto.delete();
        }
        return;
    }
    
    /* 예약·대여·폐기 상태인 실물의 수동 상태 변경 방지 */
	String oldStatus = oldItem.getStatus();
	
	if (("RESERVED".equals(oldStatus)
	        || "RENTED".equals(oldStatus)
	        || "DISCARDED".equals(oldStatus))
	        && !oldStatus.equals(status)) {
	
	    response.sendRedirect(
	        request.getContextPath() + "/share/itemForm.jsp?no=" + itemNo
	    );
	    if (pendingPhoto != null && pendingPhoto.exists()) {
	        pendingPhoto.delete();
	    }
	    return;
	}
    
    /* 예약·대여 상태로 수동 변경 방지 */
    if (("RESERVED".equals(status) || "RENTED".equals(status)) && !status.equals(oldStatus)) {
        response.sendRedirect(request.getContextPath() + "/share/itemForm.jsp?no=" + itemNo);
        if (pendingPhoto != null && pendingPhoto.exists()) {
            pendingPhoto.delete();
        }
        return;
    }

    /* 허용된 상태값 검사 */
    if (!"AVAILABLE".equals(status)
            && !"RESERVED".equals(status)
            && !"RENTED".equals(status)
            && !"CHECKING".equals(status)
            && !"REPAIR".equals(status)
            && !"DISCARDED".equals(status)) {

        response.sendRedirect(
            request.getContextPath()
            + "/share/itemForm.jsp?no="
            + itemNo
        );
        if (pendingPhoto != null && pendingPhoto.exists()) {
            pendingPhoto.delete();
        }
        return;
    }

    ItemBean bean = new ItemBean();

    bean.setItemNo(itemNo);
    bean.setProductNo(productNo);

    /* 관리번호는 수정하지 않음 */
    bean.setMgmtNo(oldItem.getMgmtNo());

    bean.setGrade(grade);
    bean.setStatus(status);
    bean.setLastCleanDate(lastCleanDate);

    /* 실물 수정 실패 시 신규 업로드 이미지 삭제 */
    boolean updateSuccess = imgr.updateItem(bean);

    if (!updateSuccess) {

        if (pendingPhoto != null && pendingPhoto.exists()) {
            pendingPhoto.delete();
        }

        out.println("<script>");
        out.println("alert('실물 수정에 실패했습니다. 다시 시도해 주세요.');");
        out.println("history.back();");
        out.println("</script>");
        return;
    }

    /* AVAILABLE 상태로 변경된 경우 반납 알림 처리 */
    if (!"AVAILABLE".equals(oldStatus)
            && "AVAILABLE".equals(status)) {

        ItemBean updatedItem = imgr.getItem(itemNo);

        if (updatedItem != null
                && "AVAILABLE".equals(updatedItem.getStatus())) {

            new RentalMgr().sendReturnAvailableAlerts(itemNo);
        }
    }

    /* 새 사진을 선택한 경우 기존 사진 교체 */
    if (photoSaved != null) {

        /* 새로 업로드한 사진 */
        File savedFile = new File(itemDir, photoSaved);

        /* 기존 실물 사진 정보 조회 */
        UploadFileBean oldFile = imgr.getItemFile(itemNo);

        /* 새 사진 DB 정보 준비 */
        UploadFileBean fileBean = new UploadFileBean();
        fileBean.setTargetNo(itemNo);
        fileBean.setOriginName(photoOrigin);
        fileBean.setSavedName(photoSaved);
        fileBean.setFileSize((int) savedFile.length());

        /* 트랜잭션으로 사진 DB 정보 교체 */
        boolean photoSuccess = imgr.replaceItemFile(fileBean);

        if (!photoSuccess) {

            /* DB 저장 실패 시 새 이미지 파일만 삭제 */
            if (savedFile.exists()) {
                savedFile.delete();
            }

            out.println("<script>");
            out.println("alert('실물 이미지 정보 저장에 실패했습니다.');");
            out.println("history.back();");
            out.println("</script>");
            return;
        }

        /* DB 저장 성공 후 기존 이미지 파일 삭제 */
        if (oldFile != null
                && oldFile.getSavedName() != null
                && !oldFile.getSavedName().equals(photoSaved)) {

            File oldPhoto = new File(itemDir, oldFile.getSavedName());

            if (oldPhoto.exists()) {
                oldPhoto.delete();
            }
        }
    }
    
    /* ═══════════════════════════════════════
    신규 등록
    ═══════════════════════════════════════ */
 } else {

     int quantity = 0;

     try {
         quantity = Integer.parseInt(quantityStr);
     } catch (Exception e) {
         response.sendRedirect(
             request.getContextPath()
             + "/share/itemForm.jsp?product_no="
             + productNo
         );
         if (pendingPhoto != null && pendingPhoto.exists()) {
             pendingPhoto.delete();
         }
         return;
     }

     /* 비정상적인 수량 방지 */
     if (quantity < 1 || quantity > 100) {
         response.sendRedirect(
             request.getContextPath()
             + "/share/itemForm.jsp?product_no="
             + productNo
         );
         if (pendingPhoto != null && pendingPhoto.exists()) {
             pendingPhoto.delete();
         }
         return;
     }
     
     /* 신규 등록: 사진 파일 준비 */
     java.util.List<String> savedNames = new java.util.ArrayList<>();
     java.util.List<Integer> fileSizes = new java.util.ArrayList<>();
     java.util.List<File> createdFiles = new java.util.ArrayList<>();

     boolean filesReady = true;

     try {
         if (photoSaved != null) {
             File originalPhoto = new File(itemDir, photoSaved);

             // 첫 번째 실물은 원본 업로드 파일 사용
             createdFiles.add(originalPhoto);
             savedNames.add(photoSaved);
             fileSizes.add(Math.toIntExact(originalPhoto.length()));

             // 두 번째 실물부터 사진 복사
             for (int i = 1; i < quantity; i++) {
                 String savedName = UploadPath.savedName(photoOrigin);
                 File copiedFile = new File(itemDir, savedName);

                 // 복사 중 실패해도 삭제할 수 있도록 먼저 기록
                 createdFiles.add(copiedFile);

                 java.nio.file.Files.copy(
                     originalPhoto.toPath(),
                     copiedFile.toPath()
                 );

                 savedNames.add(savedName);
                 fileSizes.add(Math.toIntExact(copiedFile.length()));
             }
         }

     } catch (Exception e) {
         e.printStackTrace();
         filesReady = false;
     }

     /* 사진 준비 성공 시에만 DB 등록 */
     boolean registered = false;

     if (filesReady) {
         registered = imgr.insertItemsBatch(
             productNo,
             agencyNo,
             quantity,
             grade,
             lastCleanDate,
             photoOrigin,
             savedNames,
             fileSizes
         );
     }

     /* 실패하면 신규 사진 파일 모두 삭제 */
     if (!registered) {

         for (File file : createdFiles) {
             try {
                 java.nio.file.Files.deleteIfExists(file.toPath());
             } catch (Exception e) {
                 e.printStackTrace();
             }
         }

         out.println("<script>");
         out.println("alert('실물 등록에 실패했습니다. 다시 시도해 주세요.');");
         out.println("location.href='"
             + request.getContextPath()
             + "/share/itemForm.jsp?product_no="
             + productNo
             + "';");
         out.println("</script>");
         return;
     }
 }

/* 처리 완료 후 해당 제품의 실물 목록으로 이동 */
response.sendRedirect(request.getContextPath() + "/share/itemList.jsp?product_no="
	+ productNo
    +"&nowPage="
    + nowPage
    + "&category="
    + URLEncoder.encode(category, "UTF-8")
);
%>
