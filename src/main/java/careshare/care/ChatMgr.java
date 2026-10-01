package careshare.care;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

import careshare.common.DBConnectionMgr;

/**
 * 대화방 관리 — 케어 ② 담당
 * 
 * 대상 테이블: care_link, chat_message, care_request, member, caregiver
 * 기능 코드: MAT-06, MAT-16
 */
public class ChatMgr {

	private DBConnectionMgr pool;

	public ChatMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/**
	 * 연결 단건 조회 (care_link)
	 * 헤더 표시용 돌보미/보호자 이름 및 요청서 정보를 함께 조인하여 읽는다.
	 */
	public CareLinkBean getLink(int linkNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		CareLinkBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select l.link_no, l.request_no, l.caregiver_id, l.started_by, l.status,"
			    + "       l.offer_start, l.offer_end, l.offer_pay, l.offer_msg, l.offer_date, l.reply_date, l.reg_date,"
			    + "       case when l.caregiver_id = ? then rm.name else cm.name end as partner_name,"
			    + "       r.target_type, r.gu, r.day_bit, r.start_time, r.end_time, r.status as req_status"
			    + "  from care_link l"
			    + "  join care_request r on l.request_no = r.request_no"
			    + "  join member cm on l.caregiver_id = cm.member_id"
			    + "  join member rm on r.member_id = rm.member_id"
			    + " where l.link_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setInt(2, linkNo);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				bean = new CareLinkBean();
				bean.setLinkNo(rs.getInt(1));
				bean.setRequestNo(rs.getInt(2));
				bean.setCaregiverId(rs.getString(3));
				bean.setStartedBy(rs.getString(4));
				bean.setStatus(rs.getString(5));
				bean.setOfferStart(rs.getString(6));
				bean.setOfferEnd(rs.getString(7));
				bean.setOfferPay(rs.getInt(8));
				bean.setOfferMsg(rs.getString(9));
				bean.setOfferDate(rs.getString(10));
				bean.setReplyDate(rs.getString(11));
				bean.setRegDate(rs.getString(12));
				bean.setCaregiverName(rs.getString(13)); // 상대방 이름 저장
				bean.setTargetType(rs.getString(14));
				bean.setGu(rs.getString(15));
				bean.setDayBit(rs.getString(16));
				bean.setStartTime(rs.getString(17));
				bean.setEndTime(rs.getString(18));
				bean.setRequestStatus(rs.getString(19));
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}
	
	// 기존 호출 코드 호환용
		public CareLinkBean getLink(int linkNo) {
			return getLink(linkNo, "");
		}

	/**
	 * 입장 권한 확인: 요청서 작성 보호자 또는 연결된 돌보미 본인인지 검증 (MAT-06)
	 */
	public boolean isMember(int linkNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		boolean flag = false;

		try {
			con = pool.getConnection();
			sql = "select count(*)"
			    + "  from care_link l"
			    + "  join care_request r on l.request_no = r.request_no"
			    + " where l.link_no = ? and (l.caregiver_id = ? or r.member_id = ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, memberId);
			pstmt.setString(3, memberId);
			rs = pstmt.executeQuery();

			if (rs.next() && rs.getInt(1) > 0) {
				flag = true;
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return flag;
	}

	/**
	 * 대화 메시지 목록 조회 (시간순 정렬)
	 */
	public Vector<ChatMessageBean> listMessage(int linkNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ChatMessageBean> vlist = new Vector<ChatMessageBean>();

		try {
			con = pool.getConnection();
			sql = "select msg_no, link_no, sender_id, content, read_yn, reg_date"
			    + "  from chat_message"
			    + " where link_no = ?"
			    + " order by 1 asc"; // msg_no 오름차순 (컬럼 번호 정렬 규칙)
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				ChatMessageBean bean = new ChatMessageBean();
				bean.setMsgNo(rs.getInt("msg_no"));
				bean.setLinkNo(rs.getInt("link_no"));
				bean.setSenderId(rs.getString("sender_id"));
				bean.setContent(rs.getString("content"));
				bean.setReadYn(rs.getString("read_yn"));
				bean.setRegDate(rs.getString("reg_date"));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}
	
	public Vector<ChatMessageBean> listNewMessage(int linkNo, int lastMsgNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ChatMessageBean> vlist = new Vector<ChatMessageBean>();

		try {
			con = pool.getConnection();
			sql = "select msg_no, link_no, sender_id, content, read_yn, reg_date"
			    + "  from chat_message"
			    + " where link_no = ? and msg_no > ?"
			    + " order by 1 asc";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setInt(2, lastMsgNo);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				ChatMessageBean bean = new ChatMessageBean();
				bean.setMsgNo(rs.getInt(1));
				bean.setLinkNo(rs.getInt(2));
				bean.setSenderId(rs.getString(3));
				bean.setContent(rs.getString(4));
				bean.setReadYn(rs.getString(5));
				bean.setRegDate(rs.getString(6));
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
	 * 상대방이 보낸 메시지 읽음 처리 (read_yn = 'Y')
	 */
	public void readAll(int linkNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update chat_message"
			    + "   set read_yn = 'Y'"
			    + " where link_no = ? and sender_id != ? and read_yn = 'N'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, memberId);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 로그인 회원의 진행 중인 대화방 목록 조회 (왼쪽 패널용)
	 */
	public Vector<CareLinkBean> listMyLink(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CareLinkBean> vlist = new Vector<CareLinkBean>();

		try {
			con = pool.getConnection();
			sql = "select l.link_no, l.request_no, l.caregiver_id, l.status, l.reg_date,"
			    + "       case when l.caregiver_id = ? then rm.name else cm.name end as partner_name,"
			    + "       (select count(*) from chat_message cm2 where cm2.link_no = l.link_no and cm2.sender_id != ? and cm2.read_yn = 'N') as unread_cnt"
			    + "  from care_link l"
			    + "  join care_request r on l.request_no = r.request_no"
			    + "  join member cm on l.caregiver_id = cm.member_id"
			    + "  join member rm on r.member_id = rm.member_id"
			    + " where (l.caregiver_id = ? or r.member_id = ?)"
			    + "   and l.status in ('CHAT', 'OFFERED', 'ACCEPTED')"
			    + " order by 5 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, memberId);
			pstmt.setString(3, memberId);
			pstmt.setString(4, memberId);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				CareLinkBean bean = new CareLinkBean();
				bean.setLinkNo(rs.getInt(1));
				bean.setRequestNo(rs.getInt(2));
				bean.setCaregiverId(rs.getString(3));
				bean.setStatus(rs.getString(4));
				bean.setRegDate(rs.getString(5));
				bean.setCaregiverName(rs.getString(6));
				bean.setUnreadCount(rs.getInt(7));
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
	 * 메시지 저장 및 돌보미 응답률(response_rate) 갱신 (MAT-06)
	 */
	public void insertMessage(int linkNo, String senderId, String content) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();

			// 1) 메시지 인서트
			sql = "insert into chat_message (link_no, sender_id, content, read_yn, reg_date)"
			    + " values (?, ?, ?, 'N', now())";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, senderId);
			pstmt.setString(3, content);
			pstmt.executeUpdate();
			pstmt.close();

			// 2) 돌보미가 답장한 경우: 응답률 갱신 체크
			// 해당 연결의 caregiver_id 확인
			sql = "select l.caregiver_id, l.started_by, r.member_id"
			    + "  from care_link l join care_request r on r.request_no = l.request_no"
			    + " where l.link_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();

			String caregiverId = null;
			String startedBy = null;
			String guardianId = null;
			if (rs.next()) {
				caregiverId = rs.getString(1);
				startedBy = rs.getString(2);
				guardianId = rs.getString(3);
			}
			rs.close();
			pstmt.close();

			// 상대방에게 새 메시지 알림 (NTF-02). 같은 대화방의 안 읽은 알림이 이미 있으면 또 만들지 않는다
			String partnerId = (caregiverId != null && caregiverId.equals(senderId)) ? guardianId : caregiverId;
			if (partnerId != null && !partnerId.equals(senderId)) {
				String url = "/care/chat.jsp?link_no=" + linkNo;
				sql = "select count(*) from alarm where member_id = ? and link_url = ? and read_yn = 'N'";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, partnerId);
				pstmt.setString(2, url);
				rs = pstmt.executeQuery();
				boolean already = rs.next() && rs.getInt(1) > 0;
				rs.close();
				pstmt.close();
				if (!already) {
					sql = "insert into alarm (member_id, alarm_kind, content, link_url, read_yn, reg_date)"
					    + " values (?, 'MATCH', '새 문의·메시지가 도착했습니다.', ?, 'N', now())";
					pstmt = con.prepareStatement(sql);
					pstmt.setString(1, partnerId);
					pstmt.setString(2, url);
					pstmt.executeUpdate();
					pstmt.close();
				}
			}

			// 보호자가 시작(USER)한 문의에 돌보미가 첫 메시지를 남긴 경우 응답률 재계산
			if (caregiverId != null && caregiverId.equals(senderId) && "USER".equals(startedBy)) {
				// 돌보미가 받은 보호자 문의 건수 대비 답장한 비율 계산
				sql = "select count(distinct l.link_no) as total_inquiries,"
				    + "       count(distinct case when m.sender_id = ? then l.link_no end) as answered_inquiries"
				    + "  from care_link l"
				    + "  left join chat_message m on l.link_no = m.link_no"
				    + " where l.caregiver_id = ? and l.started_by = 'USER'";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, caregiverId);
				pstmt.setString(2, caregiverId);
				rs = pstmt.executeQuery();

				if (rs.next()) {
					int total = rs.getInt("total_inquiries");
					int answered = rs.getInt("answered_inquiries");
					int rate = (total > 0) ? (int) Math.round(((double) answered / total) * 100) : 100;

					rs.close();
					pstmt.close();

					// caregiver 테이블 갱신
					sql = "update caregiver set response_rate = ? where member_id = ?";
					pstmt = con.prepareStatement(sql);
					pstmt.setInt(1, rate);
					pstmt.setString(2, caregiverId);
					pstmt.executeUpdate();
				}
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/**
	 * 문의를 시작할 수 있는지 확인한다 (MAT-06).
	 * 반환 : 0 = 가능 / 1 = 내 요청서가 아니거나 모집 중이 아님 / 2 = 진행 중 연결이 한도를 넘음
	 * 한도는 한 요청서에 일반 회원 5개, 신뢰 등급이 주의(CAUTION)이면 3개다.
	 */
	public int checkInquiry(int requestNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int result = 1;

		try {
			con = pool.getConnection();
			sql = "select r.status, m.match_grade,"
			    + "       (select count(*) from care_link l where l.request_no = r.request_no"
			    + "           and l.status in ('CHAT', 'OFFERED', 'ACCEPTED')) as link_cnt"
			    + "  from care_request r join member m on m.member_id = r.member_id"
			    + " where r.request_no = ? and r.member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();

			if (rs.next() && "RECRUIT".equals(rs.getString(1))) {
				int limit = "CAUTION".equals(rs.getString(2)) ? 3 : 5;
				result = (rs.getInt(3) >= limit) ? 2 : 0;
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return result;
	}

	/** 요청서와 돌보미 한 쌍의 연결 번호. 아직 없으면 0 */
	public int getLinkNo(int requestNo, String caregiverId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int linkNo = 0;

		try {
			con = pool.getConnection();
			sql = "select link_no from care_link where request_no = ? and caregiver_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, caregiverId);
			rs = pstmt.executeQuery();
			if (rs.next()) linkNo = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return linkNo;
	}

	/** 문의 중(CHAT) 상태로 연결을 만든다. startedBy : USER(보호자가 시작) / CAREGIVER(돌보미가 시작) */
	public void insertLink(int requestNo, String caregiverId, String startedBy) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into care_link (request_no, caregiver_id, started_by, status, reg_date)"
			    + " values (?, ?, ?, 'CHAT', now())";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, caregiverId);
			pstmt.setString(3, startedBy);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
}
