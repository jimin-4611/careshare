package careshare.share;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.HashMap;
import java.util.Vector;

import careshare.common.AlarmBean;
import careshare.common.AlarmMgr;
import careshare.common.DBConnectionMgr;

public class RentalMgr {
	private DBConnectionMgr pool;
	
	public RentalMgr() {
		pool = DBConnectionMgr.getInstance();
	}
	
	///// 쉐어② 담당 ///////////////////////////////////////////////////
	/**
	 * 기관에 접수된 대여 신청 및 대여 목록을 제품을 기준으로 조회
	 * 실물이 아직 배정되지 않은 신청 건 포함
	 */
	public Vector<RentalBean> getRentalList(int agencyNo){
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<RentalBean> vlist = new Vector<RentalBean>();
		
		try {
			con = pool.getConnection();
			sql = "select r.* from rental r "
			        + "join product p on p.product_no = r.product_no "
			        + "join member m on m.member_id = r.member_id "
			        + "where p.agency_no = ? "
			        + "order by case when r.ext_status = 'REQUESTED' and m.rent_grade = 'EXCELLENT' then 0 else 1 end, r.rental_no desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			rs = pstmt.executeQuery();
			
			while (rs.next()) {
	            RentalBean bean = new RentalBean();

	            bean.setRentalNo(rs.getInt("rental_no"));
	            bean.setProductNo(rs.getInt("product_no"));
	            bean.setItemNo(rs.getInt("item_no"));
	            bean.setMemberId(rs.getString("member_id"));
	            bean.setStartDate(rs.getString("start_date"));
	            bean.setPeriodDays(rs.getInt("period_days"));
	            bean.setDueDate(rs.getString("due_date"));
	            bean.setVisitDatetime(rs.getString("visit_datetime"));
	            bean.setUserName(rs.getString("user_name")); 
	            bean.setUserRelation(rs.getString("user_relation"));
	            bean.setUserPhone(rs.getString("user_phone"));
	            
	            //age, weight 추가
	            bean.setUserAge(rs.getInt("user_age"));
	            bean.setUserWeight(rs.getInt("user_weight"));
	            
	            // 10월 2일 추가
	            bean.setGetType(rs.getString("get_type"));
	            bean.setRecvName(rs.getString("recv_name"));
	            bean.setRecvPhone(rs.getString("recv_phone"));
	            bean.setRecvAddr(rs.getString("recv_addr"));
	            
	            bean.setGradeAgreeYn(rs.getString("grade_agree_yn"));
	            bean.setRequestMemo(rs.getString("request_memo"));
	            bean.setStatus(rs.getString("status"));
	            bean.setRejectReason(rs.getString("reject_reason"));
	            bean.setRentDate(rs.getString("rent_date"));
	            bean.setReturnDate(rs.getString("return_date"));
	            bean.setCheckResult(rs.getString("check_result"));
	            bean.setCheckMemo(rs.getString("check_memo"));
	            bean.setRegDate(rs.getString("reg_date"));
	            
	            /* 대여 연장 */
	            bean.setExtDays(rs.getInt("ext_days"));
	            bean.setExtStatus(rs.getString("ext_status"));
	            bean.setExtRejectReason(rs.getString("ext_reject_reason"));

	            vlist.add(bean);
	        }

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 기관 대여 목록의 신청자 대여 신뢰 등급을 한 번에 읽는다.
	 * RentalBean은 rental 테이블 컬럼을 기준으로 유지하고, 목록 화면의 표시용 값은 별도 맵으로 돌려준다.
	 */
	public HashMap<Integer, String> getRentalRentGradeMap(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		HashMap<Integer, String> gradeMap = new HashMap<Integer, String>();

		try {
			con = pool.getConnection();
			sql = "select r.rental_no, m.rent_grade from rental r "
					+ "join product p on p.product_no = r.product_no "
					+ "join member m on m.member_id = r.member_id "
					+ "where p.agency_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				gradeMap.put(rs.getInt("rental_no"), rs.getString("rent_grade"));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return gradeMap;
	}
	
	/**
	 * 대여 번호로 대여 신청 상세 정보를 조회
	 */
	public RentalBean getRental(int rentalNo){
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		RentalBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select * from rental where rental_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, rentalNo);
			rs = pstmt.executeQuery();
			
			if (rs.next()) {
	            bean = new RentalBean();

	            bean.setRentalNo(rs.getInt("rental_no"));
	            bean.setProductNo(rs.getInt("product_no"));
	            bean.setItemNo(rs.getInt("item_no"));
	            bean.setMemberId(rs.getString("member_id"));
	            bean.setStartDate(rs.getString("start_date"));
	            bean.setPeriodDays(rs.getInt("period_days"));
	            bean.setDueDate(rs.getString("due_date"));
	            bean.setVisitDatetime(rs.getString("visit_datetime"));
	            bean.setUserName(rs.getString("user_name"));
	            bean.setUserRelation(rs.getString("user_relation"));
	            bean.setUserPhone(rs.getString("user_phone"));
	            
	            // user_age, user_weight 추가
	            bean.setUserAge(rs.getInt("user_age"));
	            bean.setUserWeight(rs.getInt("user_weight"));
	            
	            // 10월 2일 추가
	            bean.setGetType(rs.getString("get_type"));
	            bean.setRecvName(rs.getString("recv_name"));
	            bean.setRecvPhone(rs.getString("recv_phone"));
	            bean.setRecvAddr(rs.getString("recv_addr"));
	            
	            bean.setGradeAgreeYn(rs.getString("grade_agree_yn"));
	            bean.setRequestMemo(rs.getString("request_memo"));
	            bean.setStatus(rs.getString("status"));
	            bean.setRejectReason(rs.getString("reject_reason"));
	            bean.setRentDate(rs.getString("rent_date"));
	            bean.setReturnDate(rs.getString("return_date"));
	            bean.setCheckResult(rs.getString("check_result"));
	            bean.setCheckMemo(rs.getString("check_memo"));
	            bean.setRegDate(rs.getString("reg_date"));
	            
	            /* 대여 연장 */
	            bean.setExtDays(rs.getInt("ext_days"));
	            bean.setExtStatus(rs.getString("ext_status"));
	            bean.setExtRejectReason(rs.getString("ext_reject_reason"));
	        }

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}
	
	/**
	 * 대여 신청을 승인하고 선택한 실물을 배정
	 * 대여 가능한 실물만 예약 상태로 변경하고 대여 신청을 승인 상태로 변경
	 * 두 작업은 하나의 트랜잭션으로 처리
	 */
	public void approveRental(int rentalNo, int itemNo) {
		Connection con = null;
	    PreparedStatement pstmt1 = null;
	    PreparedStatement pstmt2 = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        con.setAutoCommit(false);
			sql = "update item set status = 'RESERVED' "
			    + "where item_no = ? and status = 'AVAILABLE' "
			    + "and product_no = (select product_no from rental where rental_no = ? and status = 'REQUESTED')";
			pstmt1 = con.prepareStatement(sql);
			pstmt1.setInt(1, itemNo);
			pstmt1.setInt(2, rentalNo);

	        int itemResult = pstmt1.executeUpdate();
	        
	        if(itemResult != 1) {
	        	con.rollback();
	        	return;
	        }

	        /* 대여 신청을 승인하고 선택한 실물을 배정 */
	        sql = "update rental set item_no = ?, status = 'APPROVED' where rental_no = ? and status = 'REQUESTED'";
	        pstmt2 = con.prepareStatement(sql);
	        pstmt2.setInt(1, itemNo);
	        pstmt2.setInt(2, rentalNo);

	        int rentalResult = pstmt2.executeUpdate();
	        
	        if(rentalResult == 1) con.commit();
	        else con.rollback();
	        
	    } catch (Exception e) {
	        try {
	            if (con != null) {
	                con.rollback();
	            }
	        } catch (SQLException e2) {
	            e2.printStackTrace();
	        }
	        e.printStackTrace();
	    } finally {
	        try {
	            if (con != null) {
	                con.setAutoCommit(true);
	            }
	            if(pstmt2 != null) {
	            	pstmt2.close();
	            }
	        } catch (SQLException e) {
	            e.printStackTrace();
	        }
	        pool.freeConnection(con, pstmt1);
	    }
	}
	
	/**
	 * 대여 신청을 거절하고 거절 사유를 저장
	 */
	public void rejectRental(int rentalNo, String reason) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;
		
		try {
			con = pool.getConnection();
			sql = "update rental set status = 'REJECTED', reject_reason = ? where rental_no = ? and status = 'REQUESTED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, reason);
			pstmt.setInt(2, rentalNo);
			pstmt.executeUpdate();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
	
	/**
	 * 대여 중인 물품의 반납을 처리
	 * 대여 건을 반납 완료로 변경하고 실물을 점검 상태로 변경
	 * 두 작업은 하나의 트랜잭션으로 처리
	 */
	public void returnRental(int rentalNo, int itemNo) {
		Connection con = null;
	    PreparedStatement pstmt1 = null;
	    PreparedStatement pstmt2 = null;
	    String sql = null;
	    boolean committed = false;

	    try {
	        con = pool.getConnection();
	        con.setAutoCommit(false);

	        /* 대여 건 반납 처리 */
	        sql = "update rental set status = 'RETURNED', return_date = now() where rental_no = ? and item_no = ? and status in ('RENTED', 'OVERDUE')";

	        pstmt1 = con.prepareStatement(sql);
	        pstmt1.setInt(1, rentalNo);
	        pstmt1.setInt(2, itemNo);

	        int rentalResult = pstmt1.executeUpdate();

	        if (rentalResult != 1) {
	            con.rollback();
	            return;
	        }

	        /* 반납된 실물을 점검 상태로 변경 */
	        sql = "update item set status = 'CHECKING' where item_no = ? and status = 'RENTED'";

	        pstmt2 = con.prepareStatement(sql);
	        pstmt2.setInt(1, itemNo);

	        int itemResult = pstmt2.executeUpdate();

	        if (itemResult == 1) {
	            con.commit();
	            committed = true;
	        } else {
	            con.rollback();
	        }
	    } catch (Exception e) {
	        try {
	            if (con != null) {
	                con.rollback();
	            }
	        } catch (SQLException e2) {
	            e2.printStackTrace();
	        }
	        e.printStackTrace();
	    } finally {
	        try {
	            if (pstmt2 != null) {
	                pstmt2.close();
	            }

	            if (con != null) {
	                con.setAutoCommit(true);
	            }
	        } catch (SQLException e) {
	            e.printStackTrace();
	        }
	        pool.freeConnection(con, pstmt1);
	    }

	    if (committed) {
	        RentalBean returnedRental = getRental(rentalNo);
	        if (returnedRental != null && returnedRental.getMemberId() != null
	                && !returnedRental.getMemberId().trim().isEmpty()) {
	            updateRentGrade(returnedRental.getMemberId());
	        }
	    }
	}
	
	/**
	 * 기관의 반납 예정 대여 목록을 조회
	 * 대여 중이거나 연체된 건을 반납 예정일이 가까운 순서로 5건 조회
	 */
	public Vector<RentalBean> getReturnSchedule(int agencyNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    Vector<RentalBean> vlist = new Vector<RentalBean>();

	    try {
	        con = pool.getConnection();
	        sql = "select r.*, p.item_name from rental r "
	                + "join product p on p.product_no = r.product_no "
	                + "where p.agency_no = ? "
	                + "and r.status in ('RENTED', 'OVERDUE') "
	                + "and r.due_date is not null "
	                + "order by r.due_date asc limit 5";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        rs = pstmt.executeQuery();

	        while (rs.next()) {
	            RentalBean bean = new RentalBean();

	            bean.setRentalNo(rs.getInt("rental_no"));
	            bean.setProductNo(rs.getInt("product_no"));
	            bean.setItemNo(rs.getInt("item_no"));
	            bean.setMemberId(rs.getString("member_id"));
	            bean.setStartDate(rs.getString("start_date"));
	            bean.setPeriodDays(rs.getInt("period_days"));
	            bean.setDueDate(rs.getString("due_date"));
	            bean.setVisitDatetime(rs.getString("visit_datetime"));
	            bean.setUserName(rs.getString("user_name"));
	            bean.setUserRelation(rs.getString("user_relation"));
	            bean.setUserPhone(rs.getString("user_phone"));
	            
	            // user_weight, age 추가
	            bean.setUserAge(rs.getInt("user_age"));
	            bean.setUserWeight(rs.getInt("user_weight"));
	            
	            // 10월 2일 추가
	            bean.setGetType(rs.getString("get_type"));
	            bean.setRecvName(rs.getString("recv_name"));
	            bean.setRecvPhone(rs.getString("recv_phone"));
	            bean.setRecvAddr(rs.getString("recv_addr"));
	            
	            bean.setGradeAgreeYn(rs.getString("grade_agree_yn"));
	            bean.setRequestMemo(rs.getString("request_memo"));
	            bean.setStatus(rs.getString("status"));
	            bean.setRejectReason(rs.getString("reject_reason"));
	            bean.setRentDate(rs.getString("rent_date"));
	            bean.setReturnDate(rs.getString("return_date"));
	            bean.setCheckResult(rs.getString("check_result"));
	            bean.setCheckMemo(rs.getString("check_memo"));
	            bean.setRegDate(rs.getString("reg_date"));
	            bean.setItemName(rs.getString("item_name"));
	            
	            /* 대여 연장 */
	            bean.setExtDays(rs.getInt("ext_days"));
	            bean.setExtStatus(rs.getString("ext_status"));
	            bean.setExtRejectReason(rs.getString("ext_reject_reason"));

	            vlist.add(bean);
	        }
	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return vlist;
	}
	
	/**
	 * 승인된 대여 건의 수령을 처리
	 * 대여 상태와 배정된 실물 상태를 대여 중으로 변경하고 누적 대여 횟수를 증가
	 * 세 작업은 하나의 트랜잭션으로 처리
	 */
	public void receiveRental(int rentalNo, int itemNo) {
		Connection con = null;
	    PreparedStatement pstmt1 = null;
	    PreparedStatement pstmt2 = null;
	    PreparedStatement pstmt3 = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        con.setAutoCommit(false);

	        /* 승인된 대여 건을 대여 중으로 변경하고 수령 일시 저장 */
	        sql = "update rental set status = 'RENTED', rent_date = now() where rental_no = ? and item_no = ? and status = 'APPROVED'";
	        pstmt1 = con.prepareStatement(sql);
	        pstmt1.setInt(1, rentalNo);
	        pstmt1.setInt(2, itemNo);

	        int rentalResult = pstmt1.executeUpdate();

	        if (rentalResult != 1) {
	            con.rollback();
	            return;
	        }

	        /* 예약된 실물을 대여 중으로 변경 */
	        sql = "update item set status = 'RENTED' where item_no = ? and status = 'RESERVED'";
	        pstmt2 = con.prepareStatement(sql);
	        pstmt2.setInt(1, itemNo);

	        int itemResult = pstmt2.executeUpdate();

	        if (itemResult != 1) {
	            con.rollback();
	            return;
	        }

	        /* 실제 수령된 제품의 누적 대여 횟수 증가 */
	        sql = "update product set rental_count = rental_count + 1 "
	            + "where product_no = (select product_no from rental where rental_no = ?)";
	        pstmt3 = con.prepareStatement(sql);
	        pstmt3.setInt(1, rentalNo);

	        int productResult = pstmt3.executeUpdate();

	        if (productResult == 1) {
	            con.commit();
	        } else {
	            con.rollback();
	        }
	    } catch (Exception e) {
	        try {
	            if (con != null) {
	                con.rollback();
	            }
	        } catch (SQLException e2) {
	            e2.printStackTrace();
	        }
	        e.printStackTrace();
	    } finally {
	        try {
	            if (pstmt3 != null) {
	                pstmt3.close();
	            }
	            if (pstmt2 != null) {
	                pstmt2.close();
	            }
	            if (con != null) {
	                con.setAutoCommit(true);
	            }
	        } catch (SQLException e) {
	            e.printStackTrace();
	        }
	        pool.freeConnection(con, pstmt1);
	    }
	}
	
	/**(추가)
	 * 실물이 대여 가능 상태가 되었을 때
	 * 해당 제품의 미처리 반납 알림을 발송
	 */
	public void sendReturnAvailableAlerts(int itemNo) {
	    Connection con = null;
	    PreparedStatement selectStmt = null;
	    PreparedStatement updateStmt = null;
	    PreparedStatement alarmStmt = null;
	    ResultSet rs = null;

	    try {
	        con = pool.getConnection();
	        con.setAutoCommit(false);

	        // 미처리 알림을 잠금으로 보호
	        String sql =
	            "select ra.alert_no, ra.member_id, p.agency_no "
	          + "from return_alert ra "
	          + "join product p on ra.product_no = p.product_no "
	          + "join item i on i.product_no = p.product_no "
	          + "where i.item_no = ? "
	          + "and i.status = 'AVAILABLE' "
	          + "and ra.done_yn = 'N' "
	          + "for update";

	        selectStmt = con.prepareStatement(sql);
	        selectStmt.setInt(1, itemNo);
	        rs = selectStmt.executeQuery();

	        updateStmt = con.prepareStatement(
	            "update return_alert set done_yn = 'Y' "
	          + "where alert_no = ? and done_yn = 'N'"
	        );

	        alarmStmt = con.prepareStatement(
	            "insert into alarm "
	          + "(member_id, alarm_kind, content, link_url) "
	          + "values (?, 'RENTAL', ?, ?)"
	        );

	        while (rs.next()) {
	            int alertNo = rs.getInt("alert_no");

	            updateStmt.setInt(1, alertNo);

	            if (updateStmt.executeUpdate() != 1) {
	                continue;
	            }

	            alarmStmt.setString(1, rs.getString("member_id"));
	            alarmStmt.setString(
	                2,
	                "신청하신 물품의 대여가 가능합니다. "
	            );
	            alarmStmt.setString(
	                3,
	                "/share/agencyDetail.jsp?agency_no="
	                + rs.getInt("agency_no")
	            );

	            if (alarmStmt.executeUpdate() != 1) {
	                throw new SQLException("반납 알림 저장 실패");
	            }
	        }

	        con.commit();

	    } catch (Exception e) {
	        try {
	            if (con != null) con.rollback();
	        } catch (SQLException ex) {
	            ex.printStackTrace();
	        }
	        e.printStackTrace();

	    } finally {
	        try {
	            if (rs != null) rs.close();
	            if (alarmStmt != null) alarmStmt.close();
	            if (updateStmt != null) updateStmt.close();
	            if (selectStmt != null) selectStmt.close();
	            if (con != null) con.setAutoCommit(true);
	        } catch (SQLException e) {
	            e.printStackTrace();
	        }

	        if (con != null) {
	            pool.freeConnection(con, null);
	        }
	    }
	}
	
	/**
	 * 반납된 실물의 점검 결과를 처리
	 * 정상: AVAILABLE + 소독일 갱신 + 반납 알림
	 * 수리: REPAIR
	 * 폐기: DISCARDED
	 */

	public void checkRental(int rentalNo, int itemNo, String checkResult, String checkMemo, String cleanDate) {
	    Connection con = null;
	    PreparedStatement pstmt1 = null;
	    PreparedStatement pstmt2 = null;
	    String sql = null;
	    String itemStatus = null;
	    boolean committed = false;

	    try {
	        // 점검 결과에 따른 실물 상태 결정
	        if ("NORMAL".equals(checkResult)) {
	            itemStatus = "AVAILABLE";
	        } else if ("REPAIR".equals(checkResult)) {
	            itemStatus = "REPAIR";
	        } else if ("DISCARD".equals(checkResult)) {
	            itemStatus = "DISCARDED";
	        } else {
	            return;
	        }

	        con = pool.getConnection();
	        con.setAutoCommit(false);

	        // 1. 반납된 대여 건의 점검 결과 저장
	        sql = "update rental set check_result = ?, check_memo = ? "
	            + "where rental_no = ? and item_no = ? "
	            + "and status = 'RETURNED' "
	            + "and check_result is null";

	        pstmt1 = con.prepareStatement(sql);
	        pstmt1.setString(1, checkResult);
	        pstmt1.setString(2, checkMemo);
	        pstmt1.setInt(3, rentalNo);
	        pstmt1.setInt(4, itemNo);

	        int rentalResult = pstmt1.executeUpdate();

	        if (rentalResult != 1) {
	            con.rollback();
	            return;
	        }

	        // 2. 점검 결과에 따른 실물 상태 변경
	        if ("NORMAL".equals(checkResult)) {

	            sql = "update item set status = 'AVAILABLE', last_clean_date = ? "
	                + "where item_no = ? and status = 'CHECKING'";
	            pstmt2 = con.prepareStatement(sql);
	            pstmt2.setString(1, cleanDate);
	            pstmt2.setInt(2, itemNo);

	        } else {
	            sql = "update item set status = ? where item_no = ? and status = 'CHECKING'";
	            pstmt2 = con.prepareStatement(sql);
	            pstmt2.setString(1, itemStatus);
	            pstmt2.setInt(2, itemNo);
	        }

	        int itemResult = pstmt2.executeUpdate();

	        if (itemResult != 1) {
	            con.rollback();
	            return;
	        }

	        // 점검 결과 및 실물 상태 변경 확정
	        con.commit();
	        committed = true;

	    } catch (Exception e) {
	        try {
	            if (con != null) {
	                con.rollback();
	            }
	        } catch (SQLException e2) {
	            e2.printStackTrace();
	        }

	        e.printStackTrace();

	    } finally {
	        try {
	            if (pstmt2 != null) {
	                pstmt2.close();
	            }

	            if (con != null) {
	                con.setAutoCommit(true);
	            }
	        } catch (SQLException e) {
	            e.printStackTrace();
	        }

	        pool.freeConnection(con, pstmt1);
	    }

	    // 정상 점검이 성공한 경우에만 공통 알림 처리
	    if (committed && "NORMAL".equals(checkResult)) {
	        sendReturnAvailableAlerts(itemNo);
	    }
	}
	
	/**
	 * 회원의 대여 이력을 기준으로 대여 신뢰증급을 재산정
	 * 연체 3회 이상 또는 30일 이상 연체 시 LIMITED,
	 * 연체 1~2회는 CAUTION,
	 * 연체 없이 기한 내 반납 5회 이상이면 EXCELLENT
	 * 그 외에는 NORMAL로 처리
	 */
	public boolean updateRentGrade(String memberId) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    boolean alarmInserted = false;

	    int normalCount = 0;
	    int overdueCount = 0;
	    int maxOverdueDays = 0;
	    String rentGrade = "NORMAL";
	    String previousGrade = null;

	    try {
	        con = pool.getConnection();

	        sql = "select rent_grade from member where member_id = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setString(1, memberId);
	        rs = pstmt.executeQuery();
	        if (rs.next()) {
	            previousGrade = rs.getString(1);
	        }
	        rs.close();
	        rs = null;
	        pstmt.close();
	        pstmt = null;

			sql = "select "
			    + "sum(case when status = 'RETURNED' "
			    + "and return_date is not null and date(return_date) <= date(due_date) then 1 else 0 end), "
			    + "sum(case when "
			    + "(status = 'RETURNED' and return_date is not null and date(return_date) > date(due_date)) "
			    + "or status = 'OVERDUE' then 1 else 0 end), "
			    + "coalesce(max(case "
			    + "when status = 'RETURNED' and date(return_date) > date(due_date) "
			    + "then datediff(return_date, due_date) "
			    + "when status = 'OVERDUE' "
			    + "then datediff(curdate(), due_date) "
			    + "else 0 end), 0) "
			    + "from rental where member_id = ?";

	        pstmt = con.prepareStatement(sql);
	        pstmt.setString(1, memberId);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            normalCount = rs.getInt(1);
	            overdueCount = rs.getInt(2);
	            maxOverdueDays = rs.getInt(3);
	        }

	        rs.close();
	        pstmt.close();

	        if (overdueCount >= 3 || maxOverdueDays >= 30) {
	            rentGrade = "LIMITED";
	        } else if (overdueCount >= 1) {
	            rentGrade = "CAUTION";
	        } else if (normalCount >= 5) {
	            rentGrade = "EXCELLENT";
	        }

	        sql = "update member set rent_grade = ? where member_id = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setString(1, rentGrade);
	        pstmt.setString(2, memberId);
	        int changed = pstmt.executeUpdate();

	        String gradeName;

	        switch (rentGrade) {
	            case "EXCELLENT":
	                gradeName = "우수";
	                break;
	            case "CAUTION":
	                gradeName = "주의";
	                break;
	            case "LIMITED":
	                gradeName = "제한";
	                break;
	            default:
	                gradeName = "일반";
	                break;
	        }
	        
	        /* 실제 등급 값이 바뀐 경우에만 기존 공통 알림으로 안내한다. */
	        if (changed == 1 && previousGrade != null && !previousGrade.equals(rentGrade)) {
	            AlarmBean alarm = new AlarmBean();
	            alarm.setMemberId(memberId);
	            alarm.setAlarmKind("RENTAL");
	            alarm.setContent("대여 신뢰 등급이 변경되었습니다. 현재 등급은 " + gradeName + "입니다. 마이페이지에서 확인해 주세요.");
	            alarm.setLinkUrl("/mypage/index.jsp?tab=trust");

	            pstmt.close();
	            pstmt = null;
	            new AlarmMgr().insertAlarm(alarm);
	            alarmInserted = true;
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return alarmInserted;
	}
	
	/**
	 * 해당 기관의 반납 예정일이 지난 대여 건을 연체 상태로 변경
	 */
	public void updateOverdueRental(int agencyNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        sql = "update rental r join product p on r.product_no = p.product_no set r.status = 'OVERDUE' "
	            + "where p.agency_no = ? and r.status = 'RENTED' and r.due_date < curdate()";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        pstmt.executeUpdate();

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	}
	
	/**
	 * 해당 기관의 연체 회원 ID 목록 조회
	 */
	public Vector<String> getOverdueMemberList(int agencyNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    Vector<String> vlist = new Vector<String>();

	    try {
	        con = pool.getConnection();
	        sql = "select distinct r.member_id from rental r join product p on r.product_no = p.product_no "
	            + "where p.agency_no = ? and r.status = 'OVERDUE' order by 1";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        rs = pstmt.executeQuery();

	        while (rs.next()) {
	            vlist.add(rs.getString(1));
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return vlist;
	}
	
	/**
	 * 해당 기관의 승인 대기 중인 대여 신청 건수를 조회
	 */
	public int countRequestedRental(int agencyNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    int count = 0;

	    try {
	        con = pool.getConnection();
	        sql = "select count(*) from rental r join product p on r.product_no = p.product_no "
	            + "where p.agency_no = ? and r.status = 'REQUESTED'";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            count = rs.getInt(1);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return count;
	}
	
	/**
	 * 해당 기관의 오늘 반납 예정 대여 건수를 조회
	 */
	public int countTodayReturn(int agencyNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    int count = 0;

	    try {
	        con = pool.getConnection();
	        sql = "select count(*) from rental r join product p on r.product_no = p.product_no "
	            + "where p.agency_no = ? and r.status = 'RENTED' and r.due_date = curdate()";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            count = rs.getInt(1);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return count;
	}
	
	/**
	 * 해당 기관의 연체 중인 대여 건수를 조회
	 */
	public int countOverdueRental(int agencyNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    int count = 0;

	    try {
	        con = pool.getConnection();
	        sql = "select count(*) from rental r join product p on r.product_no = p.product_no "
	            + "where p.agency_no = ? and r.status = 'OVERDUE'";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            count = rs.getInt(1);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return count;
	}
	
	/**
	 * 해당 기관의 최근 대여 신청 5건을 조회
	 */
	public Vector<RentalBean> getRecentRentalList(int agencyNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    Vector<RentalBean> vlist = new Vector<RentalBean>();

	    try {
	        con = pool.getConnection();
	        sql = "select r.*, p.item_name from rental r join product p on r.product_no = p.product_no "
	            + "where p.agency_no = ? order by r.rental_no desc limit 5";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        rs = pstmt.executeQuery();

	        while (rs.next()) {
	            RentalBean bean = new RentalBean();

	            bean.setRentalNo(rs.getInt("rental_no"));
	            bean.setProductNo(rs.getInt("product_no"));
	            bean.setMemberId(rs.getString("member_id"));
	            bean.setUserName(rs.getString("user_name"));
	            bean.setStatus(rs.getString("status"));
	            bean.setRegDate(rs.getString("reg_date"));
	            bean.setItemName(rs.getString("item_name"));

	            vlist.add(bean);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return vlist;
	}
	
	/**
	 * 이용자가 승인 전 대여 신청을 취소한다.
	 * 본인의 REQUESTED 상태 신청만 취소할 수 있다.
	 */
	public void cancelRental(int rentalNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();

			sql = "update rental set status = 'CANCELED' "
					+ "where rental_no = ? "
					+ "and member_id = ? "
					+ "and status = 'REQUESTED'";

			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, rentalNo);
			pstmt.setString(2, memberId);

			pstmt.executeUpdate();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
	
	/** (추가)
	 * 기관이 승인 후 미수령된 대여를 취소함
	 * 대여 취소와 실물 예약 해제를 하나의 트랜잭션으로 처리
	 */
	public boolean cancelApprovedRental(int rentalNo, int agencyNo) {
	    Connection con = null;
	    PreparedStatement pstmt1 = null;
	    PreparedStatement pstmt2 = null;

	    try {
	        con = pool.getConnection();
	        con.setAutoCommit(false);
	        String sql = "update rental r "
	                + "join product p on r.product_no = p.product_no "
	                + "set r.status = 'CANCELED' "
	                + "where r.rental_no = ? and p.agency_no = ? and r.status = 'APPROVED' and r.item_no is not null";
	        pstmt1 = con.prepareStatement(sql);
	        pstmt1.setInt(1, rentalNo);
	        pstmt1.setInt(2, agencyNo);

	        if (pstmt1.executeUpdate() != 1) {
	            con.rollback();
	            return false;
	        }

	        sql = "update item i "
	                + "join rental r on i.item_no = r.item_no "
	                + "set i.status = 'AVAILABLE' "
	                + "where r.rental_no = ? and r.product_no = i.product_no and i.status = 'RESERVED'";
	        pstmt2 = con.prepareStatement(sql);
	        pstmt2.setInt(1, rentalNo);

	        if (pstmt2.executeUpdate() != 1) {
	            con.rollback();
	            return false;
	        }

	        con.commit();
	        return true;

	    } catch (Exception e) {
	        try {
	            if (con != null) con.rollback();
	        } catch (SQLException e2) {
	            e2.printStackTrace();
	        }
	        e.printStackTrace();
	        return false;

	    } finally {
	        try {
	            if (pstmt2 != null) pstmt2.close();
	            if (pstmt1 != null) pstmt1.close();
	            if (con != null) con.setAutoCommit(true);
	        } catch (SQLException e) {
	            e.printStackTrace();
	        }
	        if (con != null) pool.freeConnection(con, null);
	    }
	}
	
	/**
	 * 이용자가 대여 중인 건에 대해 연장을 신청한다.
	 * 본인의 RENTED 상태 대여만 신청할 수 있으며
	 * 연장 대기 중이거나 제품의 최대 대여 기간을 초과하면 처리하지 않는다.
	 */
	public void requestExtension(int rentalNo, String memberId, int extDays) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update rental r "
					+ "join product p on r.product_no = p.product_no "
					+ "set r.ext_days = ?, "
					+ "r.ext_status = 'REQUESTED', "
					+ "r.ext_reject_reason = null "
					+ "where r.rental_no = ? "
					+ "and r.member_id = ? "
					+ "and r.status = 'RENTED' "
					+ "and (r.ext_status is null or r.ext_status <> 'REQUESTED') "
					+ "and r.period_days + ? <= p.max_days";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, extDays);
			pstmt.setInt(2, rentalNo);
			pstmt.setString(3, memberId);
			pstmt.setInt(4, extDays);
			pstmt.executeUpdate();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
	
	/**
	 * 기관이 대여 연장 신청을 승인한다.
	 * 해당 기관의 연장 대기 중인 대여 건만 승인하며
	 * 반납 예정일과 전체 대여 기간에 신청 일수를 더한다.
	 */
	public void approveExtension(int rentalNo, int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update rental r "
					+ "join product p on r.product_no = p.product_no "
					+ "set r.due_date = date_add(r.due_date, interval r.ext_days day), "
					+ "r.period_days = r.period_days + r.ext_days, "
					+ "r.ext_status = 'APPROVED', "
					+ "r.ext_reject_reason = null "
					+ "where r.rental_no = ? "
					+ "and p.agency_no = ? "
					+ "and r.status = 'RENTED' "
					+ "and r.ext_status = 'REQUESTED' "
					+ "and r.ext_days is not null "
					+ "and r.ext_days > 0 "
					+ "and r.period_days + r.ext_days <= p.max_days";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, rentalNo);
			pstmt.setInt(2, agencyNo);
			pstmt.executeUpdate();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
	
	/**
	 * 기관이 대여 연장 신청을 거절한다.
	 * 해당 기관의 연장 대기 중인 대여 건만 거절하며
	 * 거절 사유를 저장한다.
	 */
	public void rejectExtension(int rentalNo, int agencyNo, String reason) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update rental r "
					+ "join product p on r.product_no = p.product_no "
					+ "set r.ext_status = 'REJECTED', "
					+ "r.ext_reject_reason = ? "
					+ "where r.rental_no = ? "
					+ "and p.agency_no = ? "
					+ "and r.status = 'RENTED' "
					+ "and r.ext_status = 'REQUESTED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, reason);
			pstmt.setInt(2, rentalNo);
			pstmt.setInt(3, agencyNo);
			pstmt.executeUpdate();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
	
	/**
	 * 해당 기관의 연체 대여 건 목록 조회
	 * 연체 알림 생성에 사용
	 */
	public Vector<RentalBean> getOverdueRentalList(int agencyNo) {

	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    Vector<RentalBean> vlist = new Vector<RentalBean>();

	    try {
	        con = pool.getConnection();
	        String sql = "select r.rental_no, r.member_id, r.product_no, r.due_date, p.item_name "
	                   + "from rental r "
	                   + "join product p on r.product_no = p.product_no "
	                   + "where p.agency_no = ? and r.status = 'OVERDUE'";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        rs = pstmt.executeQuery();

	        while (rs.next()) {

	            RentalBean bean = new RentalBean();

	            bean.setRentalNo(rs.getInt("rental_no"));
	            bean.setMemberId(rs.getString("member_id"));
	            bean.setProductNo(rs.getInt("product_no"));
	            bean.setDueDate(rs.getString("due_date"));
	            bean.setItemName(rs.getString("item_name"));

	            vlist.add(bean);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return vlist;
	}
	
	/**
	 * 해당 기관의 반납 1일 전 대여 건 목록 조회
	 * 반납 예정 알림 생성에 사용
	 */
	public Vector<RentalBean> getTomorrowReturnRentalList(int agencyNo) {

	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    Vector<RentalBean> vlist = new Vector<RentalBean>();

	    try {
	        con = pool.getConnection();
	        String sql = "select r.rental_no, r.member_id, r.product_no, r.due_date, p.item_name "
	                   + "from rental r "
	                   + "join product p on r.product_no = p.product_no "
	                   + "where p.agency_no = ? and r.status = 'RENTED' and r.due_date = date_add(curdate(), interval 1 day)";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        rs = pstmt.executeQuery();

	        while (rs.next()) {
	            RentalBean bean = new RentalBean();

	            bean.setRentalNo(rs.getInt("rental_no"));
	            bean.setMemberId(rs.getString("member_id"));
	            bean.setProductNo(rs.getInt("product_no"));
	            bean.setDueDate(rs.getString("due_date"));
	            bean.setItemName(rs.getString("item_name"));

	            vlist.add(bean);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return vlist;
	}
	
	/* ── 아래 둘은 쉐어① 이 만든 것. 대여 신청(RNT-01)에 쓴다 ── */
	/**
	 * 대여 신청 등록 (RNT-01)
	 * 신청 시에는 제품만 정해지고 실물은 아직 배정하지 않는다.
	 */
	public void insertRental(RentalBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		
		try {
			con = pool.getConnection();
			
			/*10월 2일 sql , pstmt 수정*/ /*10월 6일 user_age, weight 추가*/
			sql = "insert into rental "
				    + "(product_no, item_no, member_id, start_date, period_days, due_date, "
				    + "visit_datetime, user_name, user_relation, user_phone, user_age, user_weight,  "
				    + "get_type, recv_name, recv_phone, recv_addr, "
				    + "grade_agree_yn, request_memo, status, reg_date) "
				    + "values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'REQUESTED', now())";
			
			pstmt = con.prepareStatement(sql, PreparedStatement.RETURN_GENERATED_KEYS);
			
			pstmt.setInt(1, bean.getProductNo());

			/* 신청 시에는 아직 실물이 배정되지 않는다 */
			pstmt.setNull(2, java.sql.Types.INTEGER);

			pstmt.setString(3, bean.getMemberId());
			pstmt.setString(4, bean.getStartDate());
			pstmt.setInt(5, bean.getPeriodDays());
			pstmt.setString(6, bean.getDueDate());
			pstmt.setString(7, bean.getVisitDatetime());

			pstmt.setString(8, bean.getUserName());
			pstmt.setString(9, bean.getUserRelation());
			pstmt.setString(10, bean.getUserPhone());
			
			// 10월 6일 추가
			if (bean.getUserAge() == 0) {
				pstmt.setNull(11, java.sql.Types.INTEGER);
			} else {
				pstmt.setInt(11, bean.getUserAge());
			}

			if (bean.getUserWeight() == 0) {
				pstmt.setNull(12, java.sql.Types.INTEGER);
			} else {
				pstmt.setInt(12, bean.getUserWeight());
			}

			/* 10월 2일 추가 — 수령 방식 / 배송 정보 */
			pstmt.setString(13, bean.getGetType());
			pstmt.setString(14, bean.getRecvName());
			pstmt.setString(15, bean.getRecvPhone());
			pstmt.setString(16, bean.getRecvAddr());

			pstmt.setString(17, bean.getGradeAgreeYn());
			pstmt.setString(18, bean.getRequestMemo());

			pstmt.executeUpdate();
			rs = pstmt.getGeneratedKeys();

			if (rs.next()) {
				bean.setRentalNo(rs.getInt(1));
			}
			
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}
	
	/**
	 * 회원의 현재 진행 중 대여 건수를 조회한다.
	 */
	public int countActiveRental(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();

			sql = "select count(*) from rental "
				+ "where member_id = ? "
				+ "and status in ('REQUESTED', 'APPROVED', 'RENTED', 'OVERDUE')";

			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				count = rs.getInt(1);
			}

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return count;
	}
}


