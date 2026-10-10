<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.share.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="java.time.LocalDate" %>
<%!
private void rememberRentalFailure(jakarta.servlet.http.HttpSession session,
        jakarta.servlet.http.HttpServletRequest request, String message) {
    java.util.Map<String, String> formData = new java.util.LinkedHashMap<String, String>();
    String[] fieldNames = {
        "product_no", "period", "start_date", "due_date", "get_type",
        "visit_date", "visit_time", "user_name", "user_relation", "user_phone",
        "recv_name", "recv_phone", "recv_addr", "recv_addr2",
        "user_age", "user_weight", "request_memo", "grade_agree_yn"
    };

    for (String fieldName : fieldNames) {
        String fieldValue = request.getParameter(fieldName);
        if (fieldValue != null) {
            formData.put(fieldName, fieldValue);
        }
    }

    session.setAttribute("rentalFormData", formData);
    session.setAttribute("rentalError", message);
}
%>
<%

//(10월 2일 수정, 235~238줄 삭제)
/* ═════════════════════════════════════════════════════════════
   대여 처리 — act 값으로 갈라진다

     approve · reject · receive · return · check   기관이 하는 처리 (화면 16 · 쉐어②)
     cancel                                       이용자의 신청 취소 (아직 없음)
     act 없음                                      이용자의 대여 신청 (화면 12 · 쉐어①)

   쉐어①과 쉐어②가 같은 파일 이름에 각자 만들어서 합칠 때 충돌이 났다.
   둘 다 필요한 기능이라 act 로 갈라 모두 살렸다. 들어오는 곳은 셋이다.
     share/rentalForm.jsp     act 없이 신청값만 보낸다
     share/rentalManage.jsp   act 를 붙여 보낸다 (폼 5개)
     mypage/index.jsp         act=cancel 로 보낸다
   ═════════════════════════════════════════════════════════════ */

	String act = request.getParameter("act");

	/* ───────── ① act 가 있으면 기관 쪽 처리다 ───────── */
	if (act != null && !"".equals(act)) {

		if ("cancel".equals(act)) {
			/* 보호자와 돌보미 모두 본인의 대여 신청 취소 가능 */
			String memberType = (String) session.getAttribute("typeKey");

			if (!"USER".equals(memberType) && !"CAREGIVER".equals(memberType)) {
			    response.sendRedirect(request.getContextPath() + "/index.jsp");
			    return;
			}
			
			String rentalNoStr = request.getParameter("rental_no");
			
			/* 대여 번호가 없으면 마이페이지로 복귀 */
			if (rentalNoStr == null || rentalNoStr.trim().isEmpty()) {
				response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
				return;
			}
			
			try {
				int rentalNo = Integer.parseInt(rentalNoStr);
				String memberId = (String)session.getAttribute("idKey");

				RentalMgr rmgr = new RentalMgr();

				/*
				 * 본인의 REQUESTED 상태 신청만 CANCELED로 변경한다.
				 * 실제 조건 검사는 RentalMgr.cancelRental()에서도 다시 수행한다.
				 */
				rmgr.cancelRental(rentalNo, memberId);

			} catch (NumberFormatException e) {
				/* 잘못된 rental_no는 처리하지 않고 마이페이지로 복귀 */
			}
			response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
			return;
		}

		/* 나머지 act 는 기관만 쓴다 */
		if (!"AGENCY".equals(session.getAttribute("typeKey"))) {
			response.sendRedirect(request.getContextPath() + "/index.jsp");
			return;
		}
		
		if ("cancelApproved".equals(act)) {
		    String rentalNoStr = request.getParameter("rental_no");

		    try {
		        int rentalNo = Integer.parseInt(rentalNoStr);

		        String agencyMemberId = (String) session.getAttribute("idKey");
		        AgencyBean loginAgency =
		                new AgencyMgr().getAgencyByMemberId(agencyMemberId);

		        if (loginAgency != null) {
		            RentalMgr rmgr = new RentalMgr();

		            boolean canceled = rmgr.cancelApprovedRental(
		                    rentalNo, loginAgency.getAgencyNo()
		            );

		            if (canceled) {
		                RentalBean rental = rmgr.getRental(rentalNo);

		                if (rental != null && rental.getMemberId() != null) {
		                    AlarmBean alarm = new AlarmBean();
		                    alarm.setMemberId(rental.getMemberId());
		                    alarm.setAlarmKind("RENTAL");
		                    alarm.setContent("승인된 대여 신청이 기관에 의해 취소되었습니다.");
		                    alarm.setLinkUrl("/mypage/index.jsp?tab=rental");

		                    new AlarmMgr().insertAlarm(alarm);
		                }
		            }
		        }
		    } catch (NumberFormatException e) {
		        // 잘못된 대여 번호는 처리하지 않음
		    }

		    response.sendRedirect(
		        request.getContextPath() + "/share/rentalManage.jsp?st=APPROVED"
		    );
		    return;

		} else if ("approve".equals(act)) {
	    String rentalNoStr = request.getParameter("rental_no");
	    String itemNoStr = request.getParameter("item_no");
	
	    /* 필수값 확인 */
	    if (rentalNoStr == null || rentalNoStr.equals("") || itemNoStr == null || itemNoStr.equals("")) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=REQUESTED");
	        return;
	    }
	
	    try {
	        int rentalNo = Integer.parseInt(rentalNoStr);
	        int itemNo = Integer.parseInt(itemNoStr);
	
	        RentalMgr rmgr = new RentalMgr();
	        
	        RentalBean rental = rmgr.getRental(rentalNo);
            String agencyMemberId = (String)session.getAttribute("idKey");
            AgencyBean loginAgency = new AgencyMgr().getAgencyByMemberId(agencyMemberId);
            if (rental == null || loginAgency == null) {
                response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=REQUESTED");
                return;
            }
            ProductBean product = new ProductMgr().getProduct(rental.getProductNo());
            if (product == null
                    || loginAgency.getAgencyNo() != product.getAgencyNo()) {
                response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=REQUESTED");
                return;
            }
           
            ItemBean selectedItem = new ItemMgr().getItem(itemNo);

            if (rental != null && "REQUESTED".equals(rental.getStatus())
                    && selectedItem != null
                    && selectedItem.getProductNo() == rental.getProductNo()
                    && "AVAILABLE".equals(selectedItem.getStatus())) {

                rmgr.approveRental(rentalNo, itemNo);

                RentalBean updated = rmgr.getRental(rentalNo);
                if (updated != null && "APPROVED".equals(updated.getStatus())
                        && updated.getMemberId() != null && !"".equals(updated.getMemberId())) {
                    AlarmBean alarm = new AlarmBean();
                    alarm.setMemberId(updated.getMemberId());
                    alarm.setAlarmKind("RENTAL");
                    
                    alarm.setContent("'" + product.getItemName() + "' 대여 신청이 승인되었습니다."); // 물품 이름으로 나오게 변경

                    alarm.setLinkUrl("/mypage/index.jsp?tab=rental");
                    new AlarmMgr().insertAlarm(alarm);
                }
            }
	
	    } catch (NumberFormatException e) {
	        e.printStackTrace();
	    }
	}else if("reject".equals(act)){
		String rentalNoStr = request.getParameter("rental_no");
		String reason = request.getParameter("reason");
		
		/* 거절 사유 길이 검증 */
		if (reason != null && reason.trim().length() > 200) {
		    response.sendError(400, "거절 사유는 200자 이내로 입력해주세요.");
		    return;
		}
		
		/* 대여 번호와 거절 사유 확인 */
	    if (rentalNoStr == null || rentalNoStr.equals("") || reason == null || reason.trim().equals("")) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=REQUESTED");
	        return;
	    }

	    try {
	        int rentalNo = Integer.parseInt(rentalNoStr);

	        RentalMgr rmgr = new RentalMgr();
	        /* 10월 6일 병합 충돌 정리 (팀장)
	           쉐어① 쪽(로그인한 기관이 그 물품의 기관인지 확인 · 알림 200자 제한)을 기준으로 두고
	           쉐어② 쪽의 "품목명이 들어간 거절 알림" 을 합쳤다. 바로 위 승인(approve)과 같은 방식이다. */
	        RentalBean rental = rmgr.getRental(rentalNo);
            String agencyMemberId = (String)session.getAttribute("idKey");
            AgencyBean loginAgency = new AgencyMgr().getAgencyByMemberId(agencyMemberId);
            if (rental == null || loginAgency == null) {
                response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=REQUESTED");
                return;
            }
            ProductBean product = new ProductMgr().getProduct(rental.getProductNo());
            if (product == null
                    || loginAgency.getAgencyNo() != product.getAgencyNo()) {
                response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=REQUESTED");
                return;
            }
            if (rental != null && "REQUESTED".equals(rental.getStatus())) {
                rmgr.rejectRental(rentalNo, reason.trim());

                RentalBean updated = rmgr.getRental(rentalNo);
                if (updated != null && "REJECTED".equals(updated.getStatus())
                        && updated.getMemberId() != null && !"".equals(updated.getMemberId())) {
                    /* 알림에 품목명을 넣는다 (10월 6일 병합 — 주희 님 쪽 문구를 살렸다) */
                    String content = "'" + product.getItemName() + "' 대여 신청이 거절되었습니다.";
                    String rejectReason = updated.getRejectReason();
                    if (rejectReason != null && !"".equals(rejectReason.trim())) {
                        String prefix = " 사유: ";
                        /* alarm.content 는 200자까지다. 품목명이 길면 사유를 그만큼 줄인다 */
                        int length = 200 - content.length() - prefix.length();
                        if (length > 0) {
                            if (rejectReason.trim().length() > length) {
                                rejectReason = rejectReason.trim().substring(0, length);
                            } else {
                                rejectReason = rejectReason.trim();
                            }
                            content += prefix + rejectReason;
                        }
                    }

                    AlarmBean alarm = new AlarmBean();
                    alarm.setMemberId(updated.getMemberId());
                    alarm.setAlarmKind("RENTAL");
                    alarm.setContent(content);
                    alarm.setLinkUrl("/mypage/index.jsp?tab=rental");
                    new AlarmMgr().insertAlarm(alarm);
                }
            }

	    } catch (NumberFormatException e) {
	        e.printStackTrace();
	    }
	    
	    response.sendRedirect(
	    	    request.getContextPath() + "/share/rentalManage.jsp?st=REQUESTED"
	    	);
	    	return;
	    
	} else if("extendApprove".equals(act)){
		String rentalNoStr = request.getParameter("rental_no");

		/* 대여 번호 확인 */
		if (rentalNoStr == null || rentalNoStr.trim().equals("")) {
			response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RENTED");
			return;
		}

		try {
			int rentalNo = Integer.parseInt(rentalNoStr);
			String agencyMemberId = (String)session.getAttribute("idKey");

			RentalMgr rmgr = new RentalMgr();
			ProductMgr pmgr = new ProductMgr();

			int agencyNo = pmgr.getAgencyNo(agencyMemberId);
			RentalBean rental = rmgr.getRental(rentalNo);

			/*
			 * 연장 대기 중인 대여 건인지 다시 확인한다.
			 * 실제 기관 소유권과 최대 대여 기간 검사는
			 * RentalMgr.approveExtension()에서도 다시 수행한다.
			 */
			if (rental != null && "RENTED".equals(rental.getStatus()) && "REQUESTED".equals(rental.getExtStatus())) {
				ProductBean product = pmgr.getProduct(rental.getProductNo());

				/* 현재 로그인한 기관의 대여 건인지 확인 */
				if (product != null && product.getAgencyNo() == agencyNo && rental.getExtDays() > 0 && rental.getPeriodDays() + rental.getExtDays()
								<= product.getMaxDays()) {

					/* 연장 승인 */
					rmgr.approveExtension(rentalNo, agencyNo);

					/* 이용자에게 승인 알림 */
					AlarmBean alarm = new AlarmBean();
					alarm.setMemberId(rental.getMemberId());
					alarm.setAlarmKind("RENTAL");
					alarm.setContent(
						"'" + product.getItemName()
						+ "' 대여 연장 신청이 승인되었습니다. "
						+ "(연장 " + rental.getExtDays() + "일)"
					);
					alarm.setLinkUrl("/mypage/index.jsp?tab=rental");

					new AlarmMgr().insertAlarm(alarm);
				}
			}

		} catch (NumberFormatException e) {
			e.printStackTrace();
		}

		response.sendRedirect(
			request.getContextPath() + "/share/rentalManage.jsp?st=RENTED"
		);
		return;

	}else if("extendReject".equals(act)){
		String rentalNoStr = request.getParameter("rental_no");
		String reason = request.getParameter("reason");

		/* 대여 번호와 연장 거절 사유 확인 */
		if (rentalNoStr == null || rentalNoStr.trim().equals("") || reason == null || reason.trim().equals("")) {
			response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RENTED");
			return;
		}

		try {
			int rentalNo = Integer.parseInt(rentalNoStr);
			String agencyMemberId = (String)session.getAttribute("idKey");

			RentalMgr rmgr = new RentalMgr();
			ProductMgr pmgr = new ProductMgr();

			int agencyNo = pmgr.getAgencyNo(agencyMemberId);
			RentalBean rental = rmgr.getRental(rentalNo);

			/* 연장 대기 중인 건인지 다시 확인 */
			if (rental != null && "RENTED".equals(rental.getStatus()) && "REQUESTED".equals(rental.getExtStatus())) {
				ProductBean product = pmgr.getProduct(rental.getProductNo());

				/* 현재 로그인한 기관의 대여 건인지 확인 */
				if (product != null && product.getAgencyNo() == agencyNo) {
					
					/* 연장 거절 사유 길이 검증 */
					String rejectReason = reason.trim();

					if (rejectReason.length() > 200) {
					    response.sendRedirect(
					        request.getContextPath() + "/share/rentalManage.jsp?st=RENTED"
					    );
					    return;
					}

					/* 연장 거절 */
					rmgr.rejectExtension(rentalNo, agencyNo, rejectReason);

					/* 이용자에게 거절 알림 */
					AlarmBean alarm = new AlarmBean();
					alarm.setMemberId(rental.getMemberId());
					alarm.setAlarmKind("RENTAL");
					String content = "'" + product.getItemName() + "' 대여 연장 신청이 거절되었습니다. ";

					String prefix = "(사유: ";
					int availableLength = 200 - content.length() - prefix.length() - 1;
	
					if (availableLength > 0) {
					    String shortReason = rejectReason;
	
					    if (shortReason.length() > availableLength) {
					        shortReason = shortReason.substring(0, availableLength);
					    }
	
					    content += prefix + shortReason + ")";
					}
	
					if (content.length() > 200) {
					    content = content.substring(0, 200);
					}
	
					alarm.setContent(content);
						alarm.setLinkUrl("/mypage/index.jsp?tab=rental");
	
						new AlarmMgr().insertAlarm(alarm);
					}
				}
	
			} catch (NumberFormatException e) {
				e.printStackTrace();
			}

		response.sendRedirect(
			request.getContextPath() + "/share/rentalManage.jsp?st=RENTED"
		);
		return;
	} else if("receive".equals(act)){
		String rentalNoStr = request.getParameter("rental_no");
		String itemNoStr = request.getParameter("item_no");
		
		/* 대여 번호와 배정된 실물 번호 확인 */
	    if (rentalNoStr == null || rentalNoStr.equals("") || itemNoStr == null || itemNoStr.equals("")) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=APPROVED");
	        return;
	    }

	    try {
	        int rentalNo = Integer.parseInt(rentalNoStr);
	        int itemNo = Integer.parseInt(itemNoStr);

	        RentalMgr rmgr = new RentalMgr();
	        
	        RentalBean rental = rmgr.getRental(rentalNo);
			String agencyMemberId = (String) session.getAttribute("idKey");
			AgencyBean loginAgency =
			    new AgencyMgr().getAgencyByMemberId(agencyMemberId);
			
			if (rental == null || loginAgency == null) {
			    response.sendError(403, "처리 권한이 없습니다.");
			    return;
			}
			
			ProductBean product =
			    new ProductMgr().getProduct(rental.getProductNo());
			
			if (product == null ||
			    product.getAgencyNo() != loginAgency.getAgencyNo() ||
			    rental.getItemNo() != itemNo) {
			    response.sendError(403, "처리 권한이 없습니다.");
			    return;
			}
	        
	        rmgr.receiveRental(rentalNo, itemNo);

	    } catch (NumberFormatException e) {
	        e.printStackTrace();
	    }
	    
	    response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=APPROVED");
	    return;
	    
	}else if("return".equals(act)){
		String rentalNoStr = request.getParameter("rental_no");
		String itemNoStr = request.getParameter("item_no");
		
		/* 대여 번호와 실물 번호 확인 */
	    if (rentalNoStr == null || rentalNoStr.equals("") || itemNoStr == null || itemNoStr.equals("")) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RENTED");
	        return;
	    }

	    try {
	        int rentalNo = Integer.parseInt(rentalNoStr);
	        int itemNo = Integer.parseInt(itemNoStr);

	        RentalMgr rmgr = new RentalMgr();
	        
	        RentalBean rental = rmgr.getRental(rentalNo);
			String agencyMemberId = (String) session.getAttribute("idKey");
			AgencyBean loginAgency =
			    new AgencyMgr().getAgencyByMemberId(agencyMemberId);
			
			if (rental == null || loginAgency == null) {
			    response.sendError(403, "처리 권한이 없습니다.");
			    return;
			}
			
			ProductBean product =
			    new ProductMgr().getProduct(rental.getProductNo());
			
			if (product == null ||
			    product.getAgencyNo() != loginAgency.getAgencyNo() ||
			    rental.getItemNo() != itemNo) {
			    response.sendError(403, "처리 권한이 없습니다.");
			    return;
			}
	        
	        rmgr.returnRental(rentalNo, itemNo);

	    } catch (NumberFormatException e) {
	        e.printStackTrace();
	    }

	    response.sendRedirect(
	        request.getContextPath() + "/share/rentalManage.jsp?st=RENTED"
	    );
	    return;
	}else if("check".equals(act)){
		String rentalNoStr = request.getParameter("rental_no");
	    String itemNoStr = request.getParameter("item_no");
	    String checkResult = request.getParameter("check_result");
	    String checkMemo = request.getParameter("check_memo");
	    String cleanDate = request.getParameter("clean_date");
	    String cleanYn = request.getParameter("clean_yn");

	    if (rentalNoStr == null || rentalNoStr.equals("") || itemNoStr == null || itemNoStr.equals("") || checkResult == null || checkResult.equals("")) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RETURNED");
	        return;
	    }

	    // 대여 점검 결과 폐기 값은 DISCARD로 검증 (10월2일21시수정)
	    if (!"NORMAL".equals(checkResult) && !"REPAIR".equals(checkResult) && !"DISCARD".equals(checkResult)) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RETURNED");
	        return;
	    }
	    
	    /* 정상 점검인 경우에만 소독일 필수 */
	    if ("NORMAL".equals(checkResult) && (cleanDate == null || cleanDate.trim().isEmpty())) {
	        response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RETURNED");
	        return;
	    }

	    try {
	        int rentalNo = Integer.parseInt(rentalNoStr);
	        int itemNo = Integer.parseInt(itemNoStr);

	        RentalMgr rmgr = new RentalMgr();
	        
	        RentalBean rental = rmgr.getRental(rentalNo);
			String agencyMemberId = (String) session.getAttribute("idKey");
			AgencyBean loginAgency =
			    new AgencyMgr().getAgencyByMemberId(agencyMemberId);
			
			if (rental == null || loginAgency == null) {
			    response.sendError(403, "처리 권한이 없습니다.");
			    return;
			}
			
			ProductBean product =
			    new ProductMgr().getProduct(rental.getProductNo());
			
			if (product == null ||
			    product.getAgencyNo() != loginAgency.getAgencyNo() ||
			    rental.getItemNo() != itemNo) {
			    response.sendError(403, "처리 권한이 없습니다.");
			    return;
			}
	        
	        rmgr.checkRental(rentalNo, itemNo, checkResult, checkMemo, cleanDate);

	    } catch (NumberFormatException e) {
	        e.printStackTrace();
	    }
	    
	    response.sendRedirect(request.getContextPath() + "/share/rentalManage.jsp?st=RETURNED");
	    return;
	}

		/* 위 어느 act 에도 안 걸렸으면 신청 목록으로 */
	response.sendRedirect(
	    request.getContextPath() + "/share/rentalManage.jsp?st=REQUESTED"
	);
		return;
	}


/* ───────── ② act 가 없으면 이용자의 대여 신청이다 (화면 12 · 쉐어①) ───────── */

/* =========================================================
   대여 신청 처리
   담당 : 쉐어 ①
   기능 : RNT-01
   ========================================================= */

/* 1. 로그인 확인 */
String memberId = (String)session.getAttribute("idKey");

if (memberId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

if (!"USER".equals(session.getAttribute("typeKey"))
		&& !"CAREGIVER".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/share/search.jsp");
	return;
}

/* 새 신청 시 이전 실패 건의 임시값과 오류 메시지를 먼저 비운다. */
session.removeAttribute("rentalFormData");
session.removeAttribute("rentalError");


/* 2. 기본 파라미터 받기 */
int productNo = 0;
int periodDays = 0;
String productNoParam = request.getParameter("product_no");
String periodParam = request.getParameter("period");

try {
	if (productNoParam != null && !productNoParam.trim().equals("")) {
		productNo = Integer.parseInt(productNoParam.trim());
	}
} catch (NumberFormatException e) {
	productNo = 0;
}

try {
	if (periodParam != null && !periodParam.trim().equals("")) {
		periodDays = Integer.parseInt(periodParam.trim());
	}
} catch (NumberFormatException e) {
	periodDays = 0;
}

String startDate = request.getParameter("start_date");

// (10월 2일 수정)
String getType = "DELIVERY".equals(request.getParameter("get_type"))
		? "DELIVERY"
		: "VISIT";

//(10월 2일 추가 recv 써야함)
String recvName = request.getParameter("recv_name");
String recvPhone = request.getParameter("recv_phone");
String recvAddr = request.getParameter("recv_addr");

// (10월 2일 수정)
String recvAddr2 = request.getParameter("recv_addr2");

// (10월 2일 수정)
String recvAddrBase = recvAddr == null ? "" : recvAddr.trim();
String recvAddrDetail = recvAddr2 == null ? "" : recvAddr2.trim();
recvAddr = recvAddrDetail.isEmpty()
		? recvAddrBase
		: recvAddrBase + " " + recvAddrDetail;

String userName = request.getParameter("user_name");
String userRelation = request.getParameter("user_relation");
String userPhone = request.getParameter("user_phone");

//배송일 경우 받는 사람 정보를 실제 사용자 정보로 사용
if ("DELIVERY".equals(getType)) {
	userName = recvName;
	userPhone = recvPhone;
}


String visitDate = request.getParameter("visit_date");
String visitTime = request.getParameter("visit_time");

String gradeAgreeYn = "Y".equals(request.getParameter("grade_agree_yn"))
		? "Y"
		: "N";
String requestMemo = request.getParameter("request_memo");

String userAgeStr = request.getParameter("user_age");
String userWeightStr = request.getParameter("user_weight");

int userAge = 0;
int userWeight = 0;

try {
	if (userAgeStr != null && !userAgeStr.trim().equals("")) {
		userAge = Integer.parseInt(userAgeStr.trim());

		if (userAge < 0 || userAge > 120) {
			rememberRentalFailure(session, request, "쓰실 분 연세를 올바르게 입력해주세요.");
			response.sendRedirect(request.getContextPath()
					+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=input");
			return;
		}
	}

	if (userWeightStr != null && !userWeightStr.trim().equals("")) {
		userWeight = Integer.parseInt(userWeightStr.trim());

		if (userWeight < 0 || userWeight > 200) {
			rememberRentalFailure(session, request, "몸무게를 올바르게 입력해주세요.");
			response.sendRedirect(request.getContextPath()
					+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=input");
			return;
		}
	}
} catch (NumberFormatException e) {
	rememberRentalFailure(session, request, "연세 또는 몸무게를 올바르게 입력해주세요.");
	response.sendRedirect(request.getContextPath()
			+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=input");
	return;
}

/* 3. 기본값 검증 */
if (productNo <= 0) {
	rememberRentalFailure(session, request, "상품 정보를 확인해주세요.");
	response.sendRedirect(request.getContextPath() + "/share/search.jsp");
	return;
}

if (startDate == null || startDate.trim().equals("")) {
	rememberRentalFailure(session, request, "대여 예정일을 선택해주세요.");
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=date"
	);
	return;
}

if (periodDays <= 0) {
	rememberRentalFailure(session, request, "대여 기간을 선택해주세요.");

	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=period"
	);
	return;
}


/* 4. 반납 예정일은 서버에서 다시 계산한다.
      화면의 due_date 값은 믿지 않는다. */
LocalDate start = null;
LocalDate due = null;

try {
	start = LocalDate.parse(startDate);
	if (start.isBefore(LocalDate.now())) {
		rememberRentalFailure(session, request, "대여 예정일은 오늘 이후로 선택해주세요.");
		response.sendRedirect(
			request.getContextPath()
			+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=date"
		);
		return;
	}
	due = start.plusDays(periodDays);
} catch (Exception e) {
	rememberRentalFailure(session, request, "대여 예정일을 올바르게 선택해주세요.");
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=date"
	);
	return;
}


/* 5. 기관 방문일 경우 방문 정보 검증 */ /* 5번 수정(10월 2일 수정) */
String visitDatetime = null;

// [2026-10-08 수정] 관계 선택 필수 표시 및 서버 허용값 검증
boolean relationProvided = userRelation != null && !userRelation.trim().equals("");
boolean relationCodeAllowed = "SELF".equals(userRelation)
		|| "PARENT".equals(userRelation)
		|| "CHILD".equals(userRelation)
		|| "SPOUSE".equals(userRelation)
		|| "ETC".equals(userRelation);
if ((relationProvided && !relationCodeAllowed)
		|| ("VISIT".equals(getType) && !relationProvided)) {
	rememberRentalFailure(session, request, "신청자와의 관계를 선택해주세요.");
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo
		+ ("VISIT".equals(getType) ? "&error=visit" : "&error=delivery")
	);
	return;
}

if ("VISIT".equals(getType)) {

	if (userName == null || userName.trim().equals("")) {
		rememberRentalFailure(session, request, "이름을 입력해주세요.");
		response.sendRedirect(
			request.getContextPath()
			+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=visit"
		);
		return;
	}

	if (userPhone == null || userPhone.trim().equals("")) {
		rememberRentalFailure(session, request, "연락처를 입력해주세요.");
		response.sendRedirect(
			request.getContextPath()
			+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=visit"
		);
		return;
	}

	if (visitDate == null || visitDate.trim().equals("")) {
		rememberRentalFailure(session, request, "기관 방문일을 선택해주세요.");
		response.sendRedirect(
			request.getContextPath()
			+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=date"
		);
		return;
	}

	if (visitTime == null || visitTime.trim().equals("")) {
		rememberRentalFailure(session, request, "기관 방문 시간을 선택해주세요.");
		response.sendRedirect(
			request.getContextPath()
			+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=visit"
		);
		return;
	}

	try {
		LocalDate visit = LocalDate.parse(visitDate);
		LocalDate maxVisitDate = start.plusDays(6);
		if (visit.isBefore(start) || visit.isAfter(maxVisitDate)) {
			rememberRentalFailure(session, request,
					"기관 방문일은 대여 예정일로부터 7일 이내로 선택해주세요.");
			response.sendRedirect(
				request.getContextPath()
				+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=visit"
			);
			return;
		}

		if (visit.isBefore(LocalDate.now())) {
			rememberRentalFailure(session, request, "기관 방문일은 오늘 이후로 선택해주세요.");
			response.sendRedirect(
				request.getContextPath()
				+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=date"
			);
			return;
		}
	} catch (Exception e) {
		rememberRentalFailure(session, request, "기관 방문일을 올바르게 선택해주세요.");
		response.sendRedirect(
			request.getContextPath()
			+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=date"
		);
		return;
	}

	visitDatetime = visitDate + " " + visitTime + ":00";

	/* 10월 2일 수정 272부터 292까지 통째로 복사하면 될듯 */
} else if ("DELIVERY".equals(getType)) {

    if (recvName == null || recvName.trim().equals("")) {
        rememberRentalFailure(session, request, "배송 받는 분 이름을 입력해주세요.");
        response.sendRedirect(
            request.getContextPath()
            + "/share/rentalForm.jsp?product_no=" + productNo + "&error=delivery"
        );
        return;
    }

    if (recvPhone == null || recvPhone.trim().equals("")) {
        rememberRentalFailure(session, request, "배송 받는 분 연락처를 입력해주세요.");
        response.sendRedirect(
            request.getContextPath()
            + "/share/rentalForm.jsp?product_no=" + productNo + "&error=delivery"
        );
        return;
    }

    if (recvAddr == null || recvAddr.trim().equals("")) {
        rememberRentalFailure(session, request, "배송 주소를 입력해주세요.");

        response.sendRedirect(
            request.getContextPath()
            + "/share/rentalForm.jsp?product_no=" + productNo + "&error=delivery"
        );
        return;
    }

}


/* 6. 제품 확인 */
ItemMgr itemMgr = new ItemMgr();
ProductBean product = itemMgr.getProduct(productNo);

if (product == null) {
	rememberRentalFailure(session, request, "상품 정보를 확인해주세요.");
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=input"
	);
	return;
}

AgencyMgr agencyMgr = new AgencyMgr();
AgencyBean agency = agencyMgr.getAgency(product.getAgencyNo());

if (agency == null || !"APPROVED".equals(agency.getApproveStatus())) {
	rememberRentalFailure(session, request, "승인된 기관의 상품만 신청할 수 있습니다.");
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=input"
	);
	return;
}


/* 7. 최대 대여 기간 확인 */
if (product.getMaxDays() > 0 && periodDays > product.getMaxDays()) {
	rememberRentalFailure(session, request,
			"이 제품은 최대 " + product.getMaxDays() + "일까지 대여할 수 있습니다.");
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=period"
	);
	return;
}


/* 8. 현재 대여 가능한 실물이 있는지 다시 확인 */
int[] itemCount = itemMgr.getItemCount(productNo);

if (itemCount[1] <= 0) {
	rememberRentalFailure(session, request, "현재 대여 가능한 물품이 없습니다.");
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=stock"
	);
	return;
}



/* 9. 대여 신뢰 등급 확인 */
MemberMgr memberMgr = new MemberMgr();
MemberBean member = memberMgr.getMember(memberId);

if (member == null) {
	rememberRentalFailure(session, request, "회원 정보를 확인해주세요.");
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

String rentGrade = member.getRentGrade();

RentalMgr mgr = new RentalMgr();

if ("LIMITED".equals(rentGrade)) {
	rememberRentalFailure(session, request, "현재 신뢰 등급에서는 신규 대여 신청이 제한됩니다.");
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo
		+ "&error=limited"
	);
	return;
}

if ("CAUTION".equals(rentGrade)) {
	int activeCount = mgr.countActiveRental(memberId);

	if (activeCount >= 1) {
		rememberRentalFailure(session, request, "주의 등급은 동시에 1건만 대여 신청할 수 있습니다.");
		response.sendRedirect(
			request.getContextPath()
			+ "/share/rentalForm.jsp?product_no=" + productNo
			+ "&error=caution"
		);
		return;
	}
}




/* 10. RentalBean에 신청값 담기 */
RentalBean bean = new RentalBean();

bean.setProductNo(productNo);
bean.setMemberId(memberId);
bean.setStartDate(start.toString());
bean.setPeriodDays(periodDays);
bean.setDueDate(due.toString());

bean.setVisitDatetime(visitDatetime);
bean.setUserName(userName);
bean.setUserRelation(userRelation);
bean.setUserPhone(userPhone);

//age, weight 추가
bean.setUserAge(userAge);
bean.setUserWeight(userWeight);

bean.setGradeAgreeYn(gradeAgreeYn);
bean.setRequestMemo(requestMemo);

/* 10월 2일 추가 */
bean.setGetType(getType);
bean.setRecvName(recvName);
bean.setRecvPhone(recvPhone);
bean.setRecvAddr(recvAddr);

// (10월 2일 수정)
if ("VISIT".equals(getType)) {
	bean.setRecvName(null);
	bean.setRecvPhone(null);
	bean.setRecvAddr(null);
}


/* 11. DB 저장 */
mgr.insertRental(bean);

if (bean.getRentalNo() <= 0) {
	rememberRentalFailure(session, request, "대여 신청을 저장하지 못했습니다. 입력값을 확인해주세요.");
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=input"
	);
	return;
}

/* 저장에 성공한 경우에만 해당 기관 회원에게 신청 알림을 만든다. */
if (agency != null && agency.getMemberId() != null
		&& !memberId.equals(agency.getMemberId())) {
	AlarmBean alarm = new AlarmBean();
	alarm.setMemberId(agency.getMemberId());
	alarm.setAlarmKind("RENTAL");
	alarm.setContent("새 대여 신청이 접수되었습니다.");
	alarm.setLinkUrl("/share/rentalManage.jsp?st=REQUESTED");
	new AlarmMgr().insertAlarm(alarm);
}


/* 12. 처리 후 화면 이동 */
session.removeAttribute("rentalFormData");
session.removeAttribute("rentalError");
response.sendRedirect(
	request.getContextPath() + "/share/search.jsp?rental=ok"
);

%>
