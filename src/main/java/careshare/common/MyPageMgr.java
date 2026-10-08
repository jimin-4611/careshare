package careshare.common;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

import careshare.care.CareLinkBean;
import careshare.share.RentalBean;
import careshare.share.ReturnAlertBean;

/**
 * 마이페이지 조회 — 화면 22   담당 : 케어 ① (팀장)
 *
 * 마이페이지는 케어·쉐어·커뮤니티의 내 기록을 한곳에 모아 보여 준다.
 * 대여(rental)와 매칭(care_link)은 다른 사람이 맡은 Mgr 가 있지만,
 * 그쪽은 기관·돌보미 입장의 메서드라서 "이용자 한 명의 기록" 을 읽는 메서드는
 * 여기에 따로 모았다. 남의 Mgr 파일을 고치지 않으니 합칠 때 부딪치지 않는다.
 *
 * 읽기만 한다. 대여 취소·연장·후기 같은 처리는 쉐어 쪽 Proc 가 맡는다.
 * 예외 하나 — 반납 알림 신청 취소(MYP-04)는 마이페이지 기능이라 여기에 둔다.
 *
 * 내 활동(MYP-05)의 답변·댓글 목록도 여기서 읽는다 (10월 6일 추가).
 * 쓴 글 목록과 숫자는 BoardMgr.listByMember · getActivity 가 이미 읽는다.
 */
public class MyPageMgr {

	private DBConnectionMgr pool;

	public MyPageMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/**
	 * 내 대여 내역 (MYP-01 · MYP-02 · MYP-03).
	 * 최근 신청부터. 거절 사유(reject_reason)와 후기를 썼는지(reviewCount)도 같이 읽는다.
	 */
	public Vector<RentalBean> listRental(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<RentalBean> vlist = new Vector<RentalBean>();

		try {
			con = pool.getConnection();
			sql = "select r.rental_no, r.item_no, r.start_date, r.period_days, r.due_date,"
			    + "       r.status, r.reject_reason, r.rent_date, r.return_date, r.reg_date,"
			    + "       p.item_name, p.rent_fee, a.agency_no, a.agency_name,"
			    + "       (select count(*) from board b"
			    + "         where b.rental_no = r.rental_no and b.category = 'REVIEW' and b.status != 'DELETED') as review_cnt"
			    + "  from rental r"
			    + "  join product p on r.product_no = p.product_no"
			    + "  join agency  a on p.agency_no  = a.agency_no"
			    + " where r.member_id = ?"
			    + " order by 10 desc, 1 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				RentalBean bean = new RentalBean();
				bean.setRentalNo(rs.getInt("rental_no"));
				bean.setItemNo(rs.getInt("item_no"));
				bean.setMemberId(memberId);
				bean.setStartDate(rs.getString("start_date"));
				bean.setPeriodDays(rs.getInt("period_days"));
				bean.setDueDate(rs.getString("due_date"));
				bean.setStatus(rs.getString("status"));
				bean.setRejectReason(rs.getString("reject_reason"));
				bean.setRentDate(rs.getString("rent_date"));
				bean.setReturnDate(rs.getString("return_date"));
				bean.setRegDate(rs.getString("reg_date"));
				bean.setItemName(rs.getString("item_name"));
				bean.setRentFee(rs.getInt("rent_fee"));
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setReviewCount(rs.getInt("review_cnt"));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 내 반납 알림 신청 목록 (MYP-04).
	 * 아직 알림이 가지 않은 것(done_yn = 'N')만. 지금 빌릴 수 있는 실물 수도 같이 센다.
	 */
	public Vector<ReturnAlertBean> listAlert(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ReturnAlertBean> vlist = new Vector<ReturnAlertBean>();

		try {
			con = pool.getConnection();
			sql = "select r.alert_no, r.product_no, r.done_yn, r.reg_date,"
			    + "       p.item_name, a.agency_no, a.agency_name,"
			    + "       (select count(*) from item i"
			    + "         where i.product_no = p.product_no and i.status = 'AVAILABLE') as avail_cnt"
			    + "  from return_alert r"
			    + "  join product p on r.product_no = p.product_no"
			    + "  join agency  a on p.agency_no  = a.agency_no"
			    + " where r.member_id = ? and r.done_yn = 'N'"
			    + " order by 4 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				ReturnAlertBean bean = new ReturnAlertBean();
				bean.setAlertNo(rs.getInt("alert_no"));
				bean.setProductNo(rs.getInt("product_no"));
				bean.setMemberId(memberId);
				bean.setDoneYn(rs.getString("done_yn"));
				bean.setRegDate(rs.getString("reg_date"));
				bean.setItemName(rs.getString("item_name"));
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAvailableCount(rs.getInt("avail_cnt"));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 반납 알림 신청을 취소한다 (MYP-04).
	 * 번호만 바꿔 남의 신청을 지우지 못하게 아이디도 본다.
	 */
	public void deleteAlert(int alertNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "delete from return_alert where alert_no = ? and member_id = ? and done_yn = 'N'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(   1, alertNo);
			pstmt.setString(2, memberId);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 반납 알림 신청 취소 — 제품 번호로 (10월 8일 추가).
	 * 기관 상세 화면은 신청 번호 대신 제품 번호를 알고 있다. 한 회원은 제품 하나에 신청이 하나뿐이다
	 * (return_alert 의 UNIQUE(product_no, member_id)). 이미 알림이 간(done_yn = 'Y') 신청은 건드리지 않는다.
	 */
	public void deleteAlertByProduct(int productNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "delete from return_alert where product_no = ? and member_id = ? and done_yn = 'N'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(   1, productNo);
			pstmt.setString(2, memberId);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 내 요청서에 걸린 문의·제안·매칭 (MYP-09).
	 * 최근 것부터. 돌보미 이름은 매칭이 확정(ACCEPTED)되기 전에는 가린다.
	 * 상대가 보낸 읽지 않은 메시지 수도 같이 센다.
	 */
	public Vector<CareLinkBean> listMatch(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CareLinkBean> vlist = new Vector<CareLinkBean>();

		try {
			con = pool.getConnection();
			sql = "select l.link_no, l.request_no, l.caregiver_id, l.started_by, l.status,"
			    + "       l.offer_start, l.offer_end, l.offer_pay, l.reg_date,"
			    + "       r.target_type, r.gu, r.day_bit, r.start_time, r.end_time, r.status as req_status,"
			    + "       m.name,"
			    + "       (select count(*) from chat_message c"
			    + "         where c.link_no = l.link_no and c.sender_id != ? and c.read_yn = 'N') as unread"
			    + "  from care_link l"
			    + "  join care_request r on l.request_no  = r.request_no"
			    + "  join member       m on l.caregiver_id = m.member_id"
			    + " where r.member_id = ?"
			    + " order by 9 desc, 1 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				CareLinkBean bean = new CareLinkBean();
				bean.setLinkNo(rs.getInt("link_no"));
				bean.setRequestNo(rs.getInt("request_no"));
				bean.setCaregiverId(rs.getString("caregiver_id"));
				bean.setStartedBy(rs.getString("started_by"));
				bean.setStatus(rs.getString("status"));
				bean.setOfferStart(rs.getString("offer_start"));
				bean.setOfferEnd(rs.getString("offer_end"));
				bean.setOfferPay(rs.getInt("offer_pay"));
				bean.setRegDate(rs.getString("reg_date"));
				bean.setTargetType(rs.getString("target_type"));
				bean.setGu(rs.getString("gu"));
				bean.setDayBit(rs.getString("day_bit"));
				bean.setStartTime(rs.getString("start_time"));
				bean.setEndTime(rs.getString("end_time"));
				bean.setRequestStatus(rs.getString("req_status"));
				/* 매칭이 확정되기 전에는 실명을 보여 주지 않는다 */
				/* 이름 공개 규칙은 한 곳이다 : 수락되고 요청서가 확정·완료일 때만 (취소되면 다시 가린다) */
				bean.setCaregiverName(careshare.care.MatchMgr.isDisclosed(rs.getString("status"), rs.getString("req_status"))
				                      ? rs.getString("name") : maskName(rs.getString("name")));
				bean.setUnreadCount(rs.getInt("unread"));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 신뢰 등급의 산정 근거 (MYP-11). 기능 설계서 5.2 의 기준에 쓰는 숫자다.
	 *   [0] 기한 안에 반납한 횟수          [1] 연체한 횟수 (연체 중 + 늦게 반납)
	 *   [2] 매칭 완료 횟수                 [3] 확정 뒤 취소된 횟수
	 * 매칭은 보호자로 쓴 요청서와 돌보미로 맡은 요청서를 함께 센다.
	 */
	public int[] getTrustCount(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int[] cnt = new int[4];

		try {
			con = pool.getConnection();
			sql = "select"
			    + " (select count(*) from rental where member_id = ?"
			    + "     and status = 'RETURNED' and date(return_date) <= due_date),"
			    + " (select count(*) from rental where member_id = ?"
			    + "     and (status = 'OVERDUE'"
			    + "          or (status = 'RETURNED' and date(return_date) > due_date))),"
			    + " (select count(*) from care_request where (member_id = ? or caregiver_id = ?)"
			    + "     and status = 'DONE'),"
			    + " (select count(*) from care_request where (member_id = ? or caregiver_id = ?)"
			    + "     and status = 'CANCELED' and matched_date is not null"
			    + "     and (canceled_by = ? or canceled_by is null))";     // MatchMgr.updateMatchGrade 와 같은 기준 : 내가 취소한 건 (옛 건은 양쪽)
			pstmt = con.prepareStatement(sql);
			for (int i = 1; i <= 7; i++) pstmt.setString(i, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				for (int i = 0; i < 4; i++) cnt[i] = rs.getInt(i + 1);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return cnt;
	}

	/** 이름 가운데를 가린다. 김철수 → 김○○ */
	private String maskName(String name) {
		if (name == null || name.length() == 0) return "";
		StringBuffer sb = new StringBuffer();
		sb.append(name.charAt(0));
		for (int i = 1; i < name.length(); i++) sb.append("○");
		return sb.toString();
	}

	/**
	 * 내가 쓴 답변 (MYP-05). 최근 것부터 50개.
	 * 어느 질문에 단 답변인지 알 수 있게 게시글 제목과 상태를 같이 읽는다.
	 * 숫자(getActivity)와 같은 기준이라 게시글이 지워졌어도 답변은 센다. 화면에서 링크만 뺀다.
	 */
	public Vector<MyReplyBean> listMyAnswer(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<MyReplyBean> vlist = new Vector<MyReplyBean>();

		try {
			con = pool.getConnection();
			sql = "select a.answer_no, a.content, a.pick_yn, a.reg_date,"
			    + "       b.board_no, b.title, b.status"
			    + "  from answer a"
			    + "  join board  b on a.board_no = b.board_no"
			    + " where a.member_id = ?"
			    + " order by 4 desc, 1 desc"
			    + " limit 50";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				MyReplyBean bean = new MyReplyBean();
				bean.setNo(rs.getInt(1));
				bean.setContent(rs.getString(2));
				bean.setPickYn(rs.getString(3));
				bean.setRegDate(rs.getString(4));
				bean.setBoardNo(rs.getInt(5));
				bean.setBoardTitle(rs.getString(6));
				bean.setBoardStatus(rs.getString(7));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 내가 쓴 댓글 (MYP-05). 최근 것부터 50개.
	 * 댓글은 게시글(BOARD)이나 답변(ANSWER)에 달린다. 답변에 단 댓글은
	 * 그 답변이 달린 게시글로 이어 준다. 그래서 answer 를 left join 한 뒤
	 * 어느 쪽인지에 따라 게시글 번호를 고른다.
	 */
	public Vector<MyReplyBean> listMyComment(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<MyReplyBean> vlist = new Vector<MyReplyBean>();

		try {
			con = pool.getConnection();
			sql = "select c.comment_no, c.content, c.target_kind, c.reg_date,"
			    + "       b.board_no, b.title, b.status"
			    + "  from comment c"
			    + "  left join answer a on c.target_kind = 'ANSWER' and c.target_no = a.answer_no"
			    + "  join board  b"
			    + "    on b.board_no = (case when c.target_kind = 'ANSWER' then a.board_no else c.target_no end)"
			    + " where c.member_id = ?"
			    + " order by 4 desc, 1 desc"
			    + " limit 50";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				MyReplyBean bean = new MyReplyBean();
				bean.setNo(rs.getInt(1));
				bean.setContent(rs.getString(2));
				bean.setTargetKind(rs.getString(3));
				bean.setRegDate(rs.getString(4));
				bean.setBoardNo(rs.getInt(5));
				bean.setBoardTitle(rs.getString(6));
				bean.setBoardStatus(rs.getString(7));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}
}
