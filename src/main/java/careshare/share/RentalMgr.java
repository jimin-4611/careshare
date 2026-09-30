package careshare.share;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Vector;

import careshare.common.DBConnectionMgr;

public class RentalMgr {
	private DBConnectionMgr pool;
	
	public RentalMgr() {
		pool = DBConnectionMgr.getInstance();
	}
	
	// 기관에 들어온 대여 신청 / 대여 목록 조회
	public Vector<RentalBean> getRentalList(int agencyNo){
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<RentalBean> vlist = new Vector<RentalBean>();
		
		try {
			con = pool.getConnection();
			sql = "select r.* from rental r join item i on r.item_no = i.item_no "
					+ "join product p on i.product_no = p.product_no "
					+ "where p.agency_no = ? "
					+ "order by r.rental_no desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			rs = pstmt.executeQuery();
			
			while (rs.next()) {
	            RentalBean bean = new RentalBean();

	            bean.setRentalNo(rs.getInt("rental_no"));
	            bean.setItemNo(rs.getInt("item_no"));
	            bean.setMemberId(rs.getString("member_id"));
	            bean.setStartDate(rs.getString("start_date"));
	            bean.setPeriodDays(rs.getInt("period_days"));
	            bean.setDueDate(rs.getString("due_date"));
	            bean.setVisitDatetime(rs.getString("visit_datetime"));
	            bean.setUserName(rs.getString("user_name"));
	            bean.setUserRelation(rs.getString("user_relation"));
	            bean.setUserPhone(rs.getString("user_phone"));
	            bean.setGradeAgreeYn(rs.getString("grade_agree_yn"));
	            bean.setRequestMemo(rs.getString("request_memo"));
	            bean.setStatus(rs.getString("status"));
	            bean.setRejectReason(rs.getString("reject_reason"));
	            bean.setRentDate(rs.getString("rent_date"));
	            bean.setReturnDate(rs.getString("return_date"));
	            bean.setCheckResult(rs.getString("check_result"));
	            bean.setCheckMemo(rs.getString("check_memo"));
	            bean.setRegDate(rs.getString("reg_date"));

	            vlist.add(bean);
	        }

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}
	
	// 대여 신청 상세 조회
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
	            bean.setItemNo(rs.getInt("item_no"));
	            bean.setMemberId(rs.getString("member_id"));
	            bean.setStartDate(rs.getString("start_date"));
	            bean.setPeriodDays(rs.getInt("period_days"));
	            bean.setDueDate(rs.getString("due_date"));
	            bean.setVisitDatetime(rs.getString("visit_datetime"));
	            bean.setUserName(rs.getString("user_name"));
	            bean.setUserRelation(rs.getString("user_relation"));
	            bean.setUserPhone(rs.getString("user_phone"));
	            bean.setGradeAgreeYn(rs.getString("grade_agree_yn"));
	            bean.setRequestMemo(rs.getString("request_memo"));
	            bean.setStatus(rs.getString("status"));
	            bean.setRejectReason(rs.getString("reject_reason"));
	            bean.setRentDate(rs.getString("rent_date"));
	            bean.setReturnDate(rs.getString("return_date"));
	            bean.setCheckResult(rs.getString("check_result"));
	            bean.setCheckMemo(rs.getString("check_memo"));
	            bean.setRegDate(rs.getString("reg_date"));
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
	 * 대여 가능한 실물만 예약 상태로 변경하며 대여 신청과 실물 상태 변경은 하나의 트랜잭션으로 처리
	 */
	public void approveRental(int rentalNo, int itemNo) {
		Connection con = null;
	    PreparedStatement pstmt1 = null;
	    PreparedStatement pstmt2 = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        con.setAutoCommit(false);

	        // 대여 가능한 실물만 예약 상태로 변경
	        sql = "update item set status = 'RESERVED' where item_no = ? and status = 'AVAILABLE'";
	        pstmt1 = con.prepareStatement(sql);
	        pstmt1.setInt(1, itemNo);

	        int itemResult = pstmt1.executeUpdate();
	        
	        if(itemResult != 1) {
	        	con.rollback();
	        	return;
	        }

	        // 신청 상태를 승인으로 변경하고 실물 배정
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
	
	// 대여 신청 거절
	public boolean rejectRental(int rentalNo, String reason) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;
		boolean flag = false;
		
		try {
			con = pool.getConnection();
			sql = "update rental set status = 'REJECTED', reject_reason = ? where rental_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, reason);
			pstmt.setInt(2, rentalNo);
			
			if(pstmt.executeUpdate() == 1) flag = true;

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
		return flag;
	}
	
	// 반납 처리 + 실물 상태 변경 (트랜잭션 이용)
	public boolean returnRental(int rentalNo, int itemNo, String checkResult, String checkMemo, String itemStatus) {
		Connection con = null;
		PreparedStatement pstmt1 = null;
		PreparedStatement pstmt2 = null;
		boolean flag = false;

		try {
			con = pool.getConnection();
			con.setAutoCommit(false);

			// 대여 건 반납 처리
			String sql1 = "update rental set return_date = now(), check_result = ?, check_memo = ? where rental_no = ?";
			pstmt1 = con.prepareStatement(sql1);
			pstmt1.setString(1, checkResult);
			pstmt1.setString(2, checkMemo);
			pstmt1.setInt(3, rentalNo);

			int rentalResult = pstmt1.executeUpdate();

			// 실물 상태 변경
			String sql2 = "UPDATE item SET status = ? WHERE item_no = ?";
			pstmt2 = con.prepareStatement(sql2);
			pstmt2.setString(1, itemStatus);
			pstmt2.setInt(2, itemNo);

			int itemResult = pstmt2.executeUpdate();

			if (rentalResult == 1 && itemResult == 1) {
				con.commit();
				flag = true;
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
		return flag;
	}
	
	/**
	 * 기관의 반납 예정 대여 목록을 조회
	 * 대여 중 또는 연체 상태인 대여 건을 반납 예정일이 가까운 순서로 조회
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
	                + "join item i on r.item_no = i.item_no "
	                + "join product p on i.product_no = p.product_no "
	                + "where p.agency_no = ? "
	                + "and r.status in ('RENTED', 'OVERDUE') "
	                + "and r.due_date is not null "
	                + "order by r.due_date asc";

	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        rs = pstmt.executeQuery();

	        while (rs.next()) {
	            RentalBean bean = new RentalBean();

	            bean.setRentalNo(rs.getInt("rental_no"));
	            bean.setItemNo(rs.getInt("item_no"));
	            bean.setMemberId(rs.getString("member_id"));
	            bean.setStartDate(rs.getString("start_date"));
	            bean.setPeriodDays(rs.getInt("period_days"));
	            bean.setDueDate(rs.getString("due_date"));
	            bean.setVisitDatetime(rs.getString("visit_datetime"));
	            bean.setUserName(rs.getString("user_name"));
	            bean.setUserRelation(rs.getString("user_relation"));
	            bean.setUserPhone(rs.getString("user_phone"));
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

	            vlist.add(bean);
	        }
	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return vlist;
	}
}
