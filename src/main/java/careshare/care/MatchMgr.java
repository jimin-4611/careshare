package careshare.care;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

import careshare.common.DBConnectionMgr;
import careshare.common.MemberBean;

/**
 * 매칭 관리 — 케어 ② 담당
 * 대상 테이블: care_link, care_request, caregiver, caregiver_option, job_post, alarm, member
 * 기능 코드: MAT-09, MAT-10, MAT-11, MAT-12, MAT-13, TRS-02, NTF-02
 */
public class MatchMgr {

	private DBConnectionMgr pool;

	public MatchMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/**
	 * 공통 알림 생성 메서드 (NTF-02)
	 * kind 는 알림 목록(화면 21)이 구분하는 코드를 쓴다. 케어 알림은 MATCH 이고, 무슨 알림인지는 content 에 적는다.
	 */
	private void insertAlarm(Connection con, String memberId, String kind, String content, String linkUrl) throws Exception {
		PreparedStatement pstmt = null;
		String sql = "insert into alarm (member_id, alarm_kind, content, link_url, read_yn, reg_date)"
		           + " values (?, ?, ?, ?, 'N', now())";
		/* 알림 문구 칸은 200자다. 취소 사유처럼 사람이 쓴 말이 붙으면 넘칠 수 있어, 넘으면 줄이고 "…" 를 붙인다
		   (넘치면 저장이 막혀 알림이 통째로 사라지고, 같은 연결의 다른 일까지 되돌려진다) */
		String text = (content == null) ? "" : content;
		if (text.length() > 200) text = text.substring(0, 199) + "…";
		try {
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, kind);
			pstmt.setString(3, text);
			pstmt.setString(4, linkUrl);
			pstmt.executeUpdate();
		} finally {
			if (pstmt != null) pstmt.close();
		}
	}

	/** 등급 코드를 화면에 쓰는 이름으로 (알림에 CAUTION 같은 영어가 그대로 나가지 않게) */
	public static String gradeName(String grade) {
		if ("EXCELLENT".equals(grade)) return "우수";
		if ("NORMAL".equals(grade))    return "일반";
		if ("CAUTION".equals(grade))   return "주의";
		if ("LIMITED".equals(grade))   return "제한";
		return grade == null ? "" : grade;
	}

	/** 이 돌보미가 들어 있던 요청서의 추천을 다시 계산한다 (등급·평점·경험이 바뀌면 점수가 달라진다). 연결을 닫은 뒤에 부른다 */
	private void recalcRecommend(String caregiverId) {
		if (caregiverId == null || "".equals(caregiverId)) return;
		try {
			new CaregiverMgr().recalcRecommend(caregiverId);
		} catch (Exception e) {
			e.printStackTrace();
		}
	}

	/**
	 * 매칭 신뢰 등급 재산정 (TRS-02)
	 * 우수: 완료 5회 이상, 확정 후 취소 0회
	 * 주의: 확정 후 취소 1~2회
	 * 제한: 확정 후 취소 3회 이상
	 * 일반: 기본
	 *
	 * 취소 건수는 그 회원이 직접 취소한 것만 센다 (canceled_by). 취소를 당한 쪽은 세지 않는다.
	 * 누가 취소했는지 모르는 옛 건(canceled_by 가 NULL)은 예전처럼 낀 쪽 모두에게 센다.
	 */
	public void updateMatchGrade(Connection con, String memberId) {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String oldGrade = null;

		try {
			// 등급 변경 여부 비교를 위해 기존 등급을 먼저 확인한다.
			sql = "select match_grade from member where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) oldGrade = rs.getString(1);
			rs.close();
			rs = null;
			pstmt.close();
			pstmt = null;

			// 확정 후 취소 건수 조회 (matched_date 가 있는 상태에서 CANCELED 된 건)
			sql = "select count(*)"
			    + "  from care_request"
			    + " where (member_id = ? or caregiver_id = ?) and status = 'CANCELED' and matched_date is not null"
			    + "   and (canceled_by = ? or canceled_by is null)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, memberId);
			pstmt.setString(3, memberId);
			rs = pstmt.executeQuery();
			int cancelCnt = 0;
			if (rs.next()) cancelCnt = rs.getInt(1);
			rs.close();
			pstmt.close();

			// 완료 건수 조회
			sql = "select count(*)"
			    + "  from care_request"
			    + " where (member_id = ? or caregiver_id = ?) and status = 'DONE'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();
			int doneCnt = 0;
			if (rs.next()) doneCnt = rs.getInt(1);
			rs.close();
			pstmt.close();

			String newGrade = "NORMAL";
			if (cancelCnt >= 3) {
				newGrade = "LIMITED";
			} else if (cancelCnt >= 1) {
				newGrade = "CAUTION";
			} else if (doneCnt >= 5 && cancelCnt == 0) {
				newGrade = "EXCELLENT";
			}

			sql = "update member set match_grade = ? where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, newGrade);
			pstmt.setString(2, memberId);
			int changed = pstmt.executeUpdate();
			pstmt.close();
			pstmt = null;

			String updatedGrade = null;
			sql = "select match_grade from member where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) updatedGrade = rs.getString(1);
			rs.close();
			rs = null;
			pstmt.close();
			pstmt = null;

			/* 실제 매칭 등급이 바뀐 회원에게만 기존 매칭 알림으로 안내한다. */
			if (changed == 1 && oldGrade != null && updatedGrade != null
					&& !oldGrade.equals(updatedGrade)) {
				insertAlarm(con, memberId, "MATCH",
						"매칭 신뢰 등급이 변경되었습니다. 현재 등급은 "
						+ gradeName(updatedGrade) + "입니다. 마이페이지에서 확인해 주세요.",
						"/mypage/index.jsp?tab=trust");
			}

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			try { if (rs != null) rs.close(); } catch (Exception ignored) {}
			try { if (pstmt != null) pstmt.close(); } catch (Exception ignored) {}
		}
	}

	/**
	 * 제안 수락 및 매칭 확정 (MAT-09, MAT-10, NTF-02)
	 */
	public void acceptOffer(int linkNo, String memberId) {
		acceptOffer(linkNo, memberId, null);
	}

	/**
	 * ver 가 있으면 수락하려는 사람이 본 제안과 지금 제안이 같을 때만 수락한다 (제안은 수락 전까지 고칠 수 있다).
	 * 수락해도 요청서의 일정·금액은 바꾸지 않는다. 협의된 일정과 금액은 연결(care_link.offer_*)에 남는다.
	 *
	 * 한 트랜잭션으로 처리한다. 요청서 행을 먼저 잠그고(for update) 모집 중(RECRUIT)인지, 연결이 아직 제안됨(OFFERED)인지,
	 * 돌보미가 지금 확정될 수 있는 상태인지를 다시 확인한 뒤에 바꾼다.
	 * 그래서 같은 요청서의 서로 다른 제안을 동시에 수락해도 확정은 한 건만 생기고, 하나라도 실패하면 모두 되돌린다.
	 */
	public void acceptOffer(int linkNo, String memberId, String ver) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			// 받은 쪽만 수락할 수 있다 (MAT-10). 돌보미가 보낸 제안은 보호자가, 보호자가 보낸 돌봄 요청은 돌보미가 받는다
			if (!isOfferReceiver(linkNo, memberId)) return;

			con = pool.getConnection();
			con.setAutoCommit(false);

			// 1. 연결이 속한 요청서와 보호자
			sql = "select l.request_no, l.caregiver_id, r.member_id"
			    + "  from care_link l join care_request r on l.request_no = r.request_no"
			    + " where l.link_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();
			if (!rs.next()) { con.rollback(); return; }
			int requestNo = rs.getInt(1);
			String caregiverId = rs.getString(2);
			String clientId = rs.getString(3);
			rs.close();
			pstmt.close();

			// 2. 요청서 행을 잠그고 아직 모집 중인지 본다 — 동시에 다른 제안이 수락되는 것을 한 줄로 세운다
			sql = "select status from care_request where request_no = ? for update";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();
			if (!rs.next() || !"RECRUIT".equals(rs.getString(1))) { con.rollback(); return; }
			rs.close();
			pstmt.close();

			// 3. 연결을 잠그고 아직 제안됨(OFFERED)인지, 내가 본 제안 그대로인지 본다
			sql = "select status, offer_start, offer_end, offer_pay, offer_date from care_link where link_no = ? for update";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();
			if (!rs.next() || !"OFFERED".equals(rs.getString(1))) { con.rollback(); return; }
			if (ver != null) {                       // 내가 본 제안이 그 사이 고쳐졌으면 수락하지 않는다
				CareLinkBean cur = new CareLinkBean();
				cur.setOfferStart(rs.getString(2));
				cur.setOfferEnd(rs.getString(3));
				cur.setOfferPay(rs.getInt(4));
				cur.setOfferDate(rs.getString(5));
				if (!ver.equals(offerVersion(cur))) { con.rollback(); return; }
			}
			rs.close();
			pstmt.close();

			// 4. 돌보미가 지금 확정될 수 있는 상태인지 — 승인되고 활동 중이며 제한 등급이 아니어야 한다 (쉬는 중·정지·제한은 확정할 수 없다)
			sql = "select count(*) from caregiver c join member m on m.member_id = c.member_id"
			    + " where c.member_id = ? and c.approve_status = 'APPROVED' and c.active_yn = 'Y'"
			    + "   and m.status = 'ACTIVE' and m.match_grade != 'LIMITED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			rs = pstmt.executeQuery();
			boolean okCgv = rs.next() && rs.getInt(1) > 0;
			rs.close();
			pstmt.close();
			if (!okCgv) { con.rollback(); return; }

			// 5. 해당 연결 ACCEPTED 변경
			sql = "update care_link set status = 'ACCEPTED', reply_date = now() where link_no = ? and status = 'OFFERED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			if (pstmt.executeUpdate() != 1) { con.rollback(); return; }
			pstmt.close();

			// 6. 요청서 MATCHED 처리 — 요청서 자체는 그대로 두고 확정 돌보미와 확정 일시만 적는다
			sql = "update care_request"
			    + "   set status = 'MATCHED', caregiver_id = ?, matched_date = now()"
			    + " where request_no = ? and member_id = ? and status = 'RECRUIT'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			pstmt.setInt(2, requestNo);
			pstmt.setString(3, clientId);
			if (pstmt.executeUpdate() != 1) { con.rollback(); return; }
			pstmt.close();

			// 7. 탈락된 다른 돌보미들 조회 후 알림 생성 & CLOSED 처리 — 알림은 그 사람의 대화방으로 이어진다
			sql = "select link_no, caregiver_id from care_link where request_no = ? and link_no != ? and status in ('CHAT', 'OFFERED')";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setInt(2, linkNo);
			rs = pstmt.executeQuery();
			Vector<Integer> otherLinks = new Vector<Integer>();
			Vector<String> otherCaregivers = new Vector<String>();
			while (rs.next()) {
				otherLinks.addElement(rs.getInt(1));
				otherCaregivers.addElement(rs.getString(2));
			}
			rs.close();
			pstmt.close();

			sql = "update care_link set status = 'CLOSED' where request_no = ? and link_no != ? and status in ('CHAT', 'OFFERED')";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setInt(2, linkNo);
			pstmt.executeUpdate();
			pstmt.close();

			for (int i = 0; i < otherCaregivers.size(); i++) {
				insertAlarm(con, otherCaregivers.get(i), "MATCH", "문의/제안을 진행하던 요청서(#" + requestNo + ")가 다른 돌보미와 매칭이 확정되어 대화가 종료되었습니다.",
				            "/care/chat.jsp?link_no=" + otherLinks.get(i));
			}

			// 8. 구직 공고는 여기서 닫지 않는다. 매칭이 확정되면 돌보미가 마감할지 고른다 (CGV-07)
			//    → 매칭 상세(8)·돌보미 마이페이지(9-1) 의 안내에서 jobProc.jsp 로 마감한다

			// 9. 추천 결과 삭제
			sql = "delete from recommend where request_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.executeUpdate();
			pstmt.close();

			// 10. 양측 매칭 확정 알림 생성 (NTF-02)
			String url = "/care/matchDetail.jsp?link_no=" + linkNo;
			if (memberId.equals(clientId)) {         // 보호자가 돌보미의 제안을 수락
				insertAlarm(con, clientId, "MATCH", "돌봄 매칭이 확정되었습니다. 상대방의 실명과 연락처를 확인해 보세요.", url);
				insertAlarm(con, caregiverId, "MATCH", "보호자가 제안을 수락하여 매칭이 확정되었습니다.", url);
			} else {                                 // 돌보미가 보호자의 돌봄 요청을 수락
				insertAlarm(con, caregiverId, "MATCH", "돌봄 매칭이 확정되었습니다. 상대방의 실명과 연락처를 확인해 보세요.", url);
				insertAlarm(con, clientId, "MATCH", "돌보미가 돌봄 요청을 수락하여 매칭이 확정되었습니다.", url);
			}

			con.commit();

		} catch (Exception e) {
			if (con != null) { try { con.rollback(); } catch (Exception ex) {} }
			e.printStackTrace();
		} finally {
			if (con != null) { try { con.setAutoCommit(true); } catch (Exception ex) {} }
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/**
	 * 이 연결의 돌보미가 지금 확정될 수 있는 상태인지 — 승인되고 활동 중이며 정지·탈퇴·제한 등급이 아니어야 한다.
	 * acceptOffer 가 안에서 같은 확인을 하지만, 화면에 이유를 알려 주려고 먼저 물어볼 수 있게 따로 둔다.
	 */
	public boolean isCaregiverConfirmable(int linkNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		boolean ok = false;
		try {
			con = pool.getConnection();
			String sql = "select count(*) from care_link l"
			           + "  join caregiver c on c.member_id = l.caregiver_id"
			           + "  join member m on m.member_id = c.member_id"
			           + " where l.link_no = ? and c.approve_status = 'APPROVED' and c.active_yn = 'Y'"
			           + "   and m.status = 'ACTIVE' and m.match_grade != 'LIMITED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();
			ok = rs.next() && rs.getInt(1) > 0;
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return ok;
	}

	/**
	 * 제안 거절 (MAT-09)
	 */
	public void rejectOffer(int linkNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			// 받은 쪽만 거절할 수 있다. 번호와 함께 당사자(보호자 또는 돌보미)도 where 절에서 본다
			if (!isOfferReceiver(linkNo, memberId)) return;
			sql = "update care_link l"
			    + "  join care_request r on l.request_no = r.request_no"
			    + "   set l.status = 'REJECTED', l.reply_date = now()"
			    + " where l.link_no = ? and l.status = 'OFFERED' and (r.member_id = ? or l.caregiver_id = ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, memberId);
			pstmt.setString(3, memberId);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 수락 전의 대화·제안을 끝낸다 — 문의 중(CHAT)이든 제안됨(OFFERED)이든 연결의 두 사람 누구나 할 수 있다.
	 *   · 문의 중에 끝내기 = 문의 종료
	 *   · 제안됨에서 보낸 쪽이 끝내기 = 제안(돌봄 요청) 철회
	 *   · 제안됨에서 받은 쪽이 끝내기 = 거절 (rejectOffer 와 같다)
	 * 모두 연결이 거절됨(REJECTED)이 되어 대화가 닫히고, 신뢰 등급에는 아무 영향이 없다 (패널티 없음).
	 * 수락된 뒤의 거절은 취소(cancelMatch)이고 그쪽에서 먼저 거절한 사람이 패널티를 받는다.
	 * 상대에게 알림이 간다. 수락과 동시에 눌러도 상태 조건(where)이 하나만 통과시킨다.
	 * 반환 : 끝냈으면 true
	 */
	public boolean endLink(int linkNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		boolean done = false;

		try {
			con = pool.getConnection();
			con.setAutoCommit(false);

			// 연결 행을 잠그고 당사자 · 상태를 확인한다
			sql = "select l.status, l.caregiver_id, r.member_id"
			    + "  from care_link l join care_request r on r.request_no = l.request_no"
			    + " where l.link_no = ? for update";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();
			if (!rs.next()) { con.rollback(); return false; }
			String status = rs.getString(1);
			String cgv = rs.getString(2);
			String guard = rs.getString(3);
			rs.close();
			pstmt.close();
			if (memberId == null || (!memberId.equals(cgv) && !memberId.equals(guard))) { con.rollback(); return false; }
			if (!"CHAT".equals(status) && !"OFFERED".equals(status)) { con.rollback(); return false; }

			// 제안됨이면 보낸 쪽이 누구인지로 알림 문구를 정한다 (같은 트랜잭션 안에서 안내 메시지를 읽는다)
			String note;
			if ("CHAT".equals(status)) {
				note = "상대가 문의를 종료했습니다. 더 이상 대화할 수 없습니다.";
			} else {
				sql = "select sender_id from chat_message where link_no = ?"
				    + "   and (content like '[제안]%' or content like '[돌봄 요청]%') order by msg_no desc limit 1";
				pstmt = con.prepareStatement(sql);
				pstmt.setInt(1, linkNo);
				rs = pstmt.executeQuery();
				String offerer = rs.next() ? rs.getString(1) : cgv;
				rs.close();
				pstmt.close();
				note = memberId.equals(offerer) ? "상대가 보낸 제안을 철회했습니다. 더 이상 대화할 수 없습니다."
				                                 : "상대가 제안을 거절했습니다. 더 이상 대화할 수 없습니다.";
			}

			sql = "update care_link set status = 'REJECTED', reply_date = now() where link_no = ? and status = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, status);
			if (pstmt.executeUpdate() != 1) { con.rollback(); return false; }
			pstmt.close();
			pstmt = null;

			String partner = memberId.equals(cgv) ? guard : cgv;
			insertAlarm(con, partner, "MATCH", note, "/care/chat.jsp?link_no=" + linkNo);
			con.commit();
			done = true;
		} catch (Exception e) {
			if (con != null) { try { con.rollback(); } catch (Exception ex) {} }
			e.printStackTrace();
		} finally {
			if (con != null) { try { con.setAutoCommit(true); } catch (Exception ex) {} }
			pool.freeConnection(con, pstmt, rs);
		}
		return done;
	}

	/**
	 * 확정 매칭 취소 (MAT-11, TRS-02, NTF-02)
	 */
	public void cancelMatch(int requestNo, String memberId, String cancelReason) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String recalcId = null;          // 등급이 바뀐 돌보미 — 연결을 닫은 뒤 추천을 다시 계산한다

		try {
			con = pool.getConnection();
			con.setAutoCommit(false);

			// 상대방 확인
			// 계약 종료일(수락된 제안의 종료일)이 지나면 취소할 수 없다. 종료일이 없는 옛 연결은 제한하지 않는다
			sql = "select member_id, caregiver_id from care_request r where request_no = ? and status = 'MATCHED'"
			    + " and not exists (select 1 from care_link l where l.request_no = r.request_no and l.status = 'ACCEPTED'"
			    + "                  and l.offer_end is not null and l.offer_end < curdate())";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();

			String clientId = null;
			String caregiverId = null;
			if (rs.next()) {
				clientId = rs.getString(1);
				caregiverId = rs.getString(2);
			}
			rs.close();
			pstmt.close();

			if (clientId == null || (!clientId.equals(memberId) && !caregiverId.equals(memberId))) return;

			// 1. 요청서 상태 변경 (취소) — 누가 취소했는지 함께 적는다 (취소를 당한 쪽의 등급을 깎지 않으려고)
			//    이미 취소·완료된 건이면 0건이 바뀐다. 두 번 눌렀을 때 등급과 알림이 두 번 처리되지 않게 여기서 멈춘다
			sql = "update care_request set status = 'CANCELED', cancel_reason = ?, canceled_by = ?"
			    + " where request_no = ? and status = 'MATCHED' and (member_id = ? or caregiver_id = ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, cancelReason);
			pstmt.setString(2, memberId);
			pstmt.setInt(3, requestNo);
			pstmt.setString(4, memberId);
			pstmt.setString(5, memberId);
			if (pstmt.executeUpdate() != 1) { con.rollback(); return; }
			pstmt.close();

			// 2. 취소자 매칭 신뢰 등급 재산정 (TRS-02)
			updateMatchGrade(con, memberId);

			// 3. 상대방에게 취소 알림 발송 (NTF-02)
			String partnerId = memberId.equals(clientId) ? caregiverId : clientId;
			insertAlarm(con, partnerId, "MATCH", "확정되었던 돌봄 매칭(#" + requestNo + ")이 취소되었습니다. 사유: " + cancelReason, "/care/matchDetail.jsp?request_no=" + requestNo);

			con.commit();
			if (memberId.equals(caregiverId)) recalcId = caregiverId;      // 돌보미가 취소했으면 등급이 바뀌어 추천 점수가 달라진다

		} catch (Exception e) {
			if (con != null) { try { con.rollback(); } catch (Exception ex) {} }
			e.printStackTrace();
		} finally {
			if (con != null) { try { con.setAutoCommit(true); } catch (Exception ex) {} }
			pool.freeConnection(con, pstmt, rs);
		}
		recalcRecommend(recalcId);
	}

	/**
	 * 돌봄 완료 처리 (MAT-12, TRS-02, NTF-02)
	 */
	public void completeCare(int requestNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String recalcId = null;          // 경험·등급이 바뀐 돌보미 — 연결을 닫은 뒤 추천을 다시 계산한다

		try {
			con = pool.getConnection();
			con.setAutoCommit(false);

			// 1. 대상 조회
			// 계약 종료일이 지난 뒤에만 완료할 수 있다.
			// 종료일이 없는 건(끝을 정하지 않은 정기 돌봄)은 돌봄이 시작된 뒤(시작일 이후)에만 완료할 수 있다 — 확정한 날 바로 완료되지 않게
			sql = "select caregiver_id, member_id from care_request r where request_no = ? and member_id = ? and status = 'MATCHED'"
			    + " and not exists (select 1 from care_link l where l.request_no = r.request_no and l.status = 'ACCEPTED'"
			    + "                  and (l.offer_end >= curdate() or (l.offer_end is null and l.offer_start > curdate())))";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();

			String caregiverId = null;
			String clientId = null;
			if (rs.next()) {
				caregiverId = rs.getString(1);
				clientId = rs.getString(2);
			}
			rs.close();
			pstmt.close();

			if (caregiverId == null) return;

			// 2. 상태 DONE 변경 — 이미 완료·취소된 건이면 0건이 바뀐다. 두 번 눌렀을 때
			//    완료 수와 경험 태그가 두 번 올라가지 않게 여기서 멈춘다
			sql = "update care_request set status = 'DONE', done_date = now()"
			    + " where request_no = ? and member_id = ? and status = 'MATCHED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, memberId);
			if (pstmt.executeUpdate() != 1) { con.rollback(); return; }
			pstmt.close();

			// 3. 상황 태그 누적 (MAT-12)
			sql = "select tag_code from request_option where request_no = ? and kind = 'SITUATION'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();
			Vector<String> tags = new Vector<String>();
			while (rs.next()) {
				tags.addElement(rs.getString(1));
			}
			rs.close();
			pstmt.close();

			for (String tagCode : tags) {
				sql = "select count(*) from caregiver_option where member_id = ? and kind = 'EXP' and tag_code = ?";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, caregiverId);
				pstmt.setString(2, tagCode);
				rs = pstmt.executeQuery();
				boolean exists = false;
				if (rs.next() && rs.getInt(1) > 0) exists = true;
				rs.close();
				pstmt.close();

				if (exists) {
					sql = "update caregiver_option set exp_count = exp_count + 1 where member_id = ? and kind = 'EXP' and tag_code = ?";
					pstmt = con.prepareStatement(sql);
					pstmt.setString(1, caregiverId);
					pstmt.setString(2, tagCode);
					pstmt.executeUpdate();
					pstmt.close();
				} else {
					sql = "insert into caregiver_option (member_id, kind, tag_code, exp_count) values (?, 'EXP', ?, 1)";
					pstmt = con.prepareStatement(sql);
					pstmt.setString(1, caregiverId);
					pstmt.setString(2, tagCode);
					pstmt.executeUpdate();
					pstmt.close();
				}
			}

			// 4. 돌보미 매칭 완료수 갱신
			sql = "update caregiver set match_done_count = match_done_count + 1 where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			pstmt.executeUpdate();
			pstmt.close();

			// 5. 양측 매칭 신뢰 등급 갱신 (완료 5회 달성 여부 등)
			updateMatchGrade(con, clientId);
			updateMatchGrade(con, caregiverId);

			// 6. 보호자에게 후기 작성 알림 발송
			insertAlarm(con, clientId, "MATCH", "돌봄이 완료되었습니다. 돌보미에 대한 솔직한 후기를 남겨주세요.", "/care/matchDetail.jsp?request_no=" + requestNo);

			con.commit();
			recalcId = caregiverId;          // 완료 수·경험 태그·등급이 바뀌어 추천 점수가 달라진다

		} catch (Exception e) {
			if (con != null) { try { con.rollback(); } catch (Exception ex) {} }
			e.printStackTrace();
		} finally {
			if (con != null) { try { con.setAutoCommit(true); } catch (Exception ex) {} }
			pool.freeConnection(con, pstmt, rs);
		}
		recalcRecommend(recalcId);
	}

	/**
	 * 돌보미 후기 및 평점 등록 (MAT-13)
	 */
	public void insertReview(int requestNo, String memberId, int rating, String review) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String recalcId = null;          // 평점이 바뀐 돌보미 — 연결을 닫은 뒤 추천을 다시 계산한다

		try {
			con = pool.getConnection();

			sql = "select caregiver_id from care_request where request_no = ? and member_id = ? and status = 'DONE' and rating is null";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();

			String caregiverId = null;
			if (rs.next()) caregiverId = rs.getString(1);
			rs.close();
			pstmt.close();

			if (caregiverId == null) return;

			// 후기 및 평점 저장
			sql = "update care_request set rating = ?, review = ?, review_date = now()"
			    + " where request_no = ? and member_id = ? and status = 'DONE' and rating is null";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, rating);
			pstmt.setString(2, review);
			pstmt.setInt(3, requestNo);
			pstmt.setString(4, memberId);
			pstmt.executeUpdate();
			pstmt.close();

			// 돌보미 평점 및 후기 수 재계산
			sql = "select round(avg(rating), 1), count(rating) from care_request where caregiver_id = ? and status = 'DONE' and rating is not null";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			rs = pstmt.executeQuery();
			double avgRating = 0.0;
			int reviewCount = 0;
			if (rs.next()) {
				avgRating = rs.getDouble(1);
				reviewCount = rs.getInt(2);
			}
			rs.close();
			pstmt.close();

			sql = "update caregiver set avg_rating = ?, review_count = ? where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setDouble(1, avgRating);
			pstmt.setInt(2, reviewCount);
			pstmt.setString(3, caregiverId);
			pstmt.executeUpdate();
			recalcId = caregiverId;

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		recalcRecommend(recalcId);       // 평점이 바뀌면 추천 점수도 달라진다
	}

	public CareLinkBean getLink(int linkNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		CareLinkBean bean = null;
		try {
			con = pool.getConnection();
			sql = "select link_no, request_no, caregiver_id, started_by, status,"
			    + "       offer_start, offer_end, offer_pay, offer_msg, offer_date, reply_date, reg_date"
			    + "  from care_link where link_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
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
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	public boolean isMember(int linkNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		boolean flag = false;
		try {
			con = pool.getConnection();
			sql = "select count(*) from care_link l join care_request r on l.request_no = r.request_no"
			    + " where l.link_no = ? and (l.caregiver_id = ? or r.member_id = ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, memberId);
			pstmt.setString(3, memberId);
			rs = pstmt.executeQuery();
			if (rs.next() && rs.getInt(1) > 0) flag = true;
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return flag;
	}

	public CareRequestBean getRequest(int requestNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		CareRequestBean bean = null;
		try {
			con = pool.getConnection();
			sql = "select request_no, member_id, target_type, target_etc, age_range, target_gender, mobility, mobility_etc,"
			    + "       gu, dong, care_type, care_type_etc, start_date, end_date, day_bit, start_time, end_time,"
			    + "       pay, pay_nego, pref_gender, pref_cert, etc_condition, situation, offer_yn, status,"
			    + "       caregiver_id, matched_date, done_date, cancel_reason, rating, review, review_date, reg_date"
			    + "  from care_request where request_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				bean = new CareRequestBean();
				bean.setRequestNo(rs.getInt(1));
				bean.setMemberId(rs.getString(2));
				bean.setTargetType(rs.getString(3));
				bean.setTargetEtc(rs.getString(4));
				bean.setAgeRange(rs.getString(5));
				bean.setTargetGender(rs.getString(6));
				bean.setMobility(rs.getString(7));
				bean.setMobilityEtc(rs.getString(8));
				bean.setGu(rs.getString(9));
				bean.setDong(rs.getString(10));
				bean.setCareType(rs.getString(11));
				bean.setCareTypeEtc(rs.getString(12));
				bean.setStartDate(rs.getString(13));
				bean.setEndDate(rs.getString(14));
				bean.setDayBit(rs.getString(15));
				bean.setStartTime(rs.getString(16));
				bean.setEndTime(rs.getString(17));
				bean.setPay(rs.getInt(18));
				bean.setPayNego(rs.getString(19));
				bean.setPrefGender(rs.getString(20));
				bean.setPrefCert(rs.getString(21));
				bean.setEtcCondition(rs.getString(22));
				bean.setSituation(rs.getString(23));
				bean.setOfferYn(rs.getString(24));
				bean.setStatus(rs.getString(25));
				bean.setCaregiverId(rs.getString(26));
				bean.setMatchedDate(rs.getString(27));
				bean.setDoneDate(rs.getString(28));
				bean.setCancelReason(rs.getString(29));
				bean.setRating(rs.getInt(30));
				bean.setReview(rs.getString(31));
				bean.setReviewDate(rs.getString(32));
				bean.setRegDate(rs.getString(33));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	public MemberBean getMember(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		MemberBean bean = null;
		try {
			con = pool.getConnection();
			sql = "select member_id, passwd, member_type, name, phone, email, zipcode, addr1, addr2, gu,"
			    + "       care_grade_yn, rent_grade, match_grade, status, reg_date from member where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				bean = new MemberBean();
				bean.setMemberId(rs.getString(1));
				bean.setPasswd(rs.getString(2));
				bean.setMemberType(rs.getString(3));
				bean.setName(rs.getString(4));
				bean.setPhone(rs.getString(5));
				bean.setEmail(rs.getString(6));
				bean.setZipcode(rs.getString(7));
				bean.setAddr1(rs.getString(8));
				bean.setAddr2(rs.getString(9));
				bean.setGu(rs.getString(10));
				bean.setCareGradeYn(rs.getString(11));
				bean.setRentGrade(rs.getString(12));
				bean.setMatchGrade(rs.getString(13));
				bean.setStatus(rs.getString(14));
				bean.setRegDate(rs.getString(15));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	public Vector<String> listHelpOptions(int requestNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<String> list = new Vector<String>();
		try {
			con = pool.getConnection();
			sql = "select code_value from request_option where request_no = ? and kind = 'HELP' order by 1 asc";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				list.addElement(rs.getString(1));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return list;
	}

	/**
	 * 요청서의 확정된 연결 번호 (당사자만). 없으면 0.
	 * 취소·완료·후기 처리가 요청서 번호로 끝나므로, 매칭 상세(8)로 돌아올 때 연결 번호를 다시 찾는 데 쓴다.
	 */
	public int getMatchLinkNo(int requestNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int linkNo = 0;
		try {
			con = pool.getConnection();
			sql = "select l.link_no from care_link l join care_request r on r.request_no = l.request_no"
			    + " where l.request_no = ? and l.status = 'ACCEPTED' and (r.member_id = ? or l.caregiver_id = ?)"
			    + " order by 1 desc limit 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, memberId);
			pstmt.setString(3, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) linkNo = rs.getInt(1);
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return linkNo;
	}

	/* ═══════════════════════════════════════════════════════════════
	   제안(MAT-07)과 돌봄 요청(MAT-08)
	   ── 제안 : 승인된 돌보미가, 모집 중이고 제안 받기가 켜진 요청서에 보낸다 (돌보미 → 보호자)
	   ── 돌봄 요청 : 보호자가, 구직 중인 공고의 돌보미에게 자기 요청서로 보낸다 (보호자 → 돌보미)
	   둘 다 요청서와 돌보미 한 쌍의 연결을 만들거나 기존 연결을 써서 상태를 OFFERED 로 바꾸고
	   일정·금액·메시지를 기록한다. 받은 쪽만 수락·거절할 수 있다 (MAT-10).

	   ★ 누가 보냈는지는 care_link 에 칸이 없다. started_by 는 "대화를 시작한 쪽" 이라 쓸 수 없다
	      (보호자가 먼저 문의하고 돌보미가 제안하는 경우가 흔하다). 그래서 보낼 때 대화방에
	      "[제안] " / "[돌봄 요청] " 로 시작하는 안내 메시지를 보낸 사람 이름으로 남기고,
	      가장 최근 안내 메시지를 보낸 사람을 보낸 쪽으로 읽는다 (getOfferer).
	      안내 메시지가 없는 옛 데이터는 돌보미가 보낸 제안으로 본다.
	      사용자가 같은 글머리로 안내를 흉내 내지 못하게 chatProc · chatStart 가 막는다 (isMarker).
	      care_link 에 offer_by 같은 칸을 두면 이 우회가 필요 없으므로, DB 를 바꿀 수 있게 되면 그쪽이 낫다.
	   ═══════════════════════════════════════════════════════════════ */

	public static final String MARK_OFFER   = "[제안] ";
	public static final String MARK_REQUEST = "[돌봄 요청] ";

	/** 사용자가 직접 쓴 메시지가 안내 메시지 글머리를 흉내 내는지 */
	public static boolean isMarker(String content) {
		return content != null && (content.startsWith("[제안]") || content.startsWith("[돌봄 요청]"));
	}

	/** 제안·요청을 보낸 사람의 아이디. 안내 메시지가 없으면 돌보미(옛 데이터) */
	public String getOfferer(int linkNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String offerer = null;
		try {
			con = pool.getConnection();
			sql = "select sender_id from chat_message where link_no = ?"
			    + "   and (content like '[제안]%' or content like '[돌봄 요청]%')"
			    + " order by msg_no desc limit 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				offerer = rs.getString(1);
			} else {
				rs.close();
				pstmt.close();
				sql = "select caregiver_id from care_link where link_no = ?";
				pstmt = con.prepareStatement(sql);
				pstmt.setInt(1, linkNo);
				rs = pstmt.executeQuery();
				if (rs.next()) offerer = rs.getString(1);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return offerer;
	}

	/** 그 연결에서 제안·요청을 받은 쪽이 memberId 인지 (보낸 사람의 반대편 당사자) */
	public boolean isOfferReceiver(int linkNo, String memberId) {
		CareLinkBean link = getLink(linkNo);
		if (link == null || memberId == null) return false;
		CareRequestBean req = getRequest(link.getRequestNo());
		if (req == null) return false;
		String offerer = getOfferer(linkNo);
		String receiver = link.getCaregiverId().equals(offerer) ? req.getMemberId() : link.getCaregiverId();
		return memberId.equals(receiver);
	}

	/**
	 * 돌보미가 이 요청서에 제안을 보낼 수 있는지 (MAT-07).
	 * 반환 : 0 가능 / 1 제안을 받을 수 없는 요청서(모집 중 아님·제안 받기 꺼짐·내가 쓴 것)
	 *        2 이미 제안했거나 연결이 끝난 요청서 / 3 오늘 보낸 제안이 10건 / 4 승인·활동 중인 돌보미가 아님(제한 등급 포함)
	 *        5 그 요청서의 진행 중 연결이 한도(일반 5개, 신뢰 등급이 주의이면 3개)에 참
	 */
	public int checkOffer(int requestNo, String caregiverId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int result = 1;

		try {
			con = pool.getConnection();

			sql = "select count(*) from caregiver c join member m on m.member_id = c.member_id"
			    + " where c.member_id = ? and c.approve_status = 'APPROVED' and c.active_yn = 'Y'"
			    + "   and m.status = 'ACTIVE' and m.match_grade != 'LIMITED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			rs = pstmt.executeQuery();
			boolean okCgv = rs.next() && rs.getInt(1) > 0;
			rs.close();
			pstmt.close();
			if (!okCgv) return 4;

			sql = "select r.member_id, g.match_grade,"
			    + "       (select count(*) from care_link l where l.request_no = r.request_no"
			    + "           and l.status in ('CHAT', 'OFFERED', 'ACCEPTED')) as link_cnt"
			    + "  from care_request r join member g on g.member_id = r.member_id"
			    + " where r.request_no = ? and r.status = 'RECRUIT' and r.offer_yn = 'Y' and r.member_id != ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, caregiverId);
			rs = pstmt.executeQuery();
			if (!rs.next()) return 1;
			int limit = "CAUTION".equals(rs.getString(2)) ? 3 : 5;
			int linkCnt = rs.getInt(3);
			rs.close();
			pstmt.close();

			sql = "select status from care_link where request_no = ? and caregiver_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, caregiverId);
			rs = pstmt.executeQuery();
			boolean hasLink = rs.next();
			if (hasLink && !"CHAT".equals(rs.getString(1))) return 2;   // 이미 제안했거나 끝난 연결
			rs.close();
			pstmt.close();

			sql = "select count(*) from chat_message where sender_id = ? and content like '[제안]%' and content not like '[제안] 수정됨%' and date(reg_date) = curdate()";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			rs = pstmt.executeQuery();
			if (rs.next() && rs.getInt(1) >= 10) return 3;

			if (!hasLink && linkCnt >= limit) return 5;                  // 새 연결일 때만 한도를 센다
			result = 0;
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return result;
	}

	/** 제안 보내기 — 연결이 없으면 만들고, 문의 중(CHAT)이면 제안됨(OFFERED)으로 바꾼다. 보호자에게 알림이 간다 */
	public void insertOffer(int requestNo, String caregiverId, String offerStart, String offerEnd, int offerPay, String offerMsg) {
		saveOffer(requestNo, caregiverId, null, offerStart, offerEnd, offerPay, offerMsg, true);
	}

	/**
	 * 보호자가 돌봄 요청을 보낼 수 있는지 (MAT-08).
	 * 반환 : 0 가능 / 1 요청을 받을 수 없는 돌보미(승인·활동 중이 아님, 제한 등급, 구직 중인 공고 없음, 본인)
	 *        2 내 모집 중 요청서가 아님 / 3 이미 요청했거나 연결이 끝난 사이 / 4 그 요청서의 진행 중 연결이 한도에 참
	 */
	public int checkRequestSend(int requestNo, int postNo, String caregiverId, String guardianId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int result = 1;

		try {
			con = pool.getConnection();

			if (caregiverId == null || caregiverId.equals(guardianId)) return 1;
			sql = "select count(*) from caregiver c join member m on m.member_id = c.member_id"
			    + "  join job_post p on p.member_id = c.member_id"
			    + " where c.member_id = ? and c.approve_status = 'APPROVED' and c.active_yn = 'Y'"
			    + "   and m.status = 'ACTIVE' and m.match_grade != 'LIMITED'"
			    + "   and p.post_no = ? and p.status = 'OPEN' and p.end_date >= curdate()";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			pstmt.setInt(2, postNo);
			rs = pstmt.executeQuery();
			boolean okCgv = rs.next() && rs.getInt(1) > 0;
			rs.close();
			pstmt.close();
			if (!okCgv) return 1;

			sql = "select g.match_grade,"
			    + "       (select count(*) from care_link l where l.request_no = r.request_no"
			    + "           and l.status in ('CHAT', 'OFFERED', 'ACCEPTED')) as link_cnt"
			    + "  from care_request r join member g on g.member_id = r.member_id"
			    + " where r.request_no = ? and r.member_id = ? and r.status = 'RECRUIT'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, guardianId);
			rs = pstmt.executeQuery();
			if (!rs.next()) return 2;
			int limit = "CAUTION".equals(rs.getString(1)) ? 3 : 5;
			int linkCnt = rs.getInt(2);
			rs.close();
			pstmt.close();

			sql = "select status from care_link where request_no = ? and caregiver_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, caregiverId);
			rs = pstmt.executeQuery();
			boolean hasLink = rs.next();
			if (hasLink && !"CHAT".equals(rs.getString(1))) return 3;
			if (!hasLink && linkCnt >= limit) return 4;
			result = 0;
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return result;
	}

	/** 돌봄 요청 보내기 — 일정은 요청서의 기간을 쓰고, 금액과 메시지를 기록한다. 돌보미에게 알림이 간다 */
	public void insertRequestSend(int requestNo, String caregiverId, String guardianId, int offerPay, String offerMsg) {
		saveOffer(requestNo, caregiverId, guardianId, null, null, offerPay, offerMsg, false);
	}

	/**
	 * 제안·돌봄 요청을 연결에 기록한다.
	 * fromCaregiver 가 true 면 돌보미가 보낸 제안(offerStart·End 를 받는다), false 면 보호자가 보낸 돌봄 요청(요청서의 기간을 쓴다).
	 * 연결 · 안내 메시지 · 알림을 한 트랜잭션으로 저장한다.
	 */
	private void saveOffer(int requestNo, String caregiverId, String guardianId, String offerStart, String offerEnd,
	                       int offerPay, String offerMsg, boolean fromCaregiver) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();
			con.setAutoCommit(false);

			// 보호자와 요청서 기간
			sql = "select member_id, start_date, end_date, care_type from care_request where request_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();
			if (!rs.next()) { con.rollback(); return; }
			String ownerId = rs.getString(1);
			if (!fromCaregiver) {
				offerStart = rs.getString(2);
				offerEnd   = rs.getString(3);
				/* 하루 돌봄은 종료일을 적지 않아 end_date 가 비어 있다. 그대로 두면 계약 종료일이 없는 것이 되어
				   확정한 날 바로 "돌봄 완료" 를 누를 수 있다. 하루 돌봄은 시작한 그날이 종료일이다 */
				if (offerEnd == null && "ONEDAY".equals(rs.getString(4))) offerEnd = offerStart;
			}
			rs.close();
			pstmt.close();

			// 기존 연결
			sql = "select link_no from care_link where request_no = ? and caregiver_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, caregiverId);
			rs = pstmt.executeQuery();
			int linkNo = rs.next() ? rs.getInt(1) : 0;
			rs.close();
			pstmt.close();

			if (linkNo == 0) {
				sql = "insert into care_link (request_no, caregiver_id, started_by, status,"
				    + "                       offer_start, offer_end, offer_pay, offer_msg, offer_date, reg_date)"
				    + " values (?, ?, ?, 'OFFERED', ?, ?, ?, ?, now(), now())";
				pstmt = con.prepareStatement(sql, java.sql.Statement.RETURN_GENERATED_KEYS);
				pstmt.setInt(1, requestNo);
				pstmt.setString(2, caregiverId);
				pstmt.setString(3, fromCaregiver ? "CAREGIVER" : "USER");
				pstmt.setString(4, offerStart);
				pstmt.setString(5, offerEnd);
				pstmt.setInt(6, offerPay);
				pstmt.setString(7, offerMsg);
				pstmt.executeUpdate();
				rs = pstmt.getGeneratedKeys();
				if (rs.next()) linkNo = rs.getInt(1);
				rs.close();
				pstmt.close();
			} else {
				sql = "update care_link set status = 'OFFERED', offer_start = ?, offer_end = ?, offer_pay = ?,"
				    + "       offer_msg = ?, offer_date = now()"
				    + " where link_no = ? and status = 'CHAT'";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, offerStart);
				pstmt.setString(2, offerEnd);
				pstmt.setInt(3, offerPay);
				pstmt.setString(4, offerMsg);
				pstmt.setInt(5, linkNo);
				if (pstmt.executeUpdate() == 0) { con.rollback(); return; }
				pstmt.close();
			}
			if (linkNo == 0) { con.rollback(); return; }

			// 대화방에 남기는 안내 메시지 — 누가 보냈는지의 기록이기도 하다 (getOfferer)
			String senderId = fromCaregiver ? caregiverId : guardianId;
			String summary = (fromCaregiver ? MARK_OFFER : MARK_REQUEST)
			    + (offerStart == null ? "" : offerStart + (offerEnd == null ? " 부터" : " ~ " + offerEnd) + " · ")
			    + (offerPay > 0 ? "시간당 " + String.format("%,d", offerPay) + "원" : "금액 협의")
			    + ((offerMsg != null && !"".equals(offerMsg)) ? "\n" + offerMsg : "");
			if (summary.length() > 1000) summary = summary.substring(0, 1000);
			sql = "insert into chat_message (link_no, sender_id, content, read_yn, reg_date) values (?, ?, ?, 'N', now())";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, senderId);
			pstmt.setString(3, summary);
			pstmt.executeUpdate();
			pstmt.close();

			// 받는 쪽 알림 (NTF-02) — 제안 도착 / 돌봄 요청 도착
			insertAlarm(con, fromCaregiver ? ownerId : caregiverId, "MATCH",
			            fromCaregiver ? "내 요청서에 제안이 도착했습니다." : "보호자의 돌봄 요청이 도착했습니다.",
			            "/care/chat.jsp?link_no=" + linkNo);

			con.commit();
		} catch (Exception e) {
			if (con != null) { try { con.rollback(); } catch (Exception ex) {} }
			e.printStackTrace();
		} finally {
			if (con != null) { try { con.setAutoCommit(true); } catch (Exception ex) {} }
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/* ═══════════════════════════════════════════════════════════════
	   대화방 · 매칭 상태 규칙 — 화면마다 따로 판단하지 않도록 여기 한 곳에서 정한다.

	   연결 상태(care_link.status)와 요청서 상태(care_request.status), 후기 여부로 정한다.
	     CHAT  + RECRUIT                   문의 중            단계 1
	     OFFERED + RECRUIT                 제안됨             단계 2
	     ACCEPTED + MATCHED                진행 중            단계 3
	     ACCEPTED + DONE (후기 없음)        완료               단계 4
	     ACCEPTED + DONE (후기 있음)        후기               단계 5   · 종료된 대화
	     ACCEPTED + CANCELED               취소됨                     · 종료된 대화
	     REJECTED / CLOSED                 거절됨 / 종료됨            · 종료된 대화
	     CHAT·OFFERED 인데 요청서가 RECRUIT 이 아님   종료됨           · 종료된 대화
	   종료된 대화에서는 메시지를 보낼 수 없다.

	   실명 · 연락처 · 주소는 "수락되고 요청서가 확정(MATCHED)이거나 완료(DONE)" 일 때만 보인다.
	   취소되면 다시 가린다 (이미 본 정보를 되돌릴 수는 없으니 표시용이다).
	   ═══════════════════════════════════════════════════════════════ */

	/** 상대의 실명·연락처·주소를 보여도 되는지 */
	public static boolean isDisclosed(String linkStatus, String reqStatus) {
		return "ACCEPTED".equals(linkStatus) && ("MATCHED".equals(reqStatus) || "DONE".equals(reqStatus));
	}

	/** 종료된 대화인지 — 메시지를 보낼 수 없고 목록에서는 "종료된 채팅" 에서만 보인다 */
	public static boolean isEnded(String linkStatus, String reqStatus, boolean reviewed) {
		if ("REJECTED".equals(linkStatus) || "CLOSED".equals(linkStatus)) return true;
		if ("CHAT".equals(linkStatus) || "OFFERED".equals(linkStatus)) return !"RECRUIT".equals(reqStatus);
		if ("ACCEPTED".equals(linkStatus)) return "CANCELED".equals(reqStatus) || ("DONE".equals(reqStatus) && reviewed);
		return false;
	}

	/** 진행 단계 1 문의 · 2 제안 · 3 진행 중 · 4 완료 · 5 후기. 거절·종료·취소는 멈춘 자리까지다 */
	public static int stage(String linkStatus, String reqStatus, boolean reviewed, boolean offered) {
		if ("ACCEPTED".equals(linkStatus)) {
			if ("DONE".equals(reqStatus)) return reviewed ? 5 : 4;
			return 3;
		}
		if ("OFFERED".equals(linkStatus) || "REJECTED".equals(linkStatus)) return 2;
		if ("CLOSED".equals(linkStatus)) return offered ? 2 : 1;
		return 1;   // CHAT
	}

	/** 대화방 목록·상세에 보일 상태 이름 */
	public static String statusLabel(String linkStatus, String reqStatus, boolean reviewed) {
		if ("REJECTED".equals(linkStatus)) return "거절됨";
		if ("CLOSED".equals(linkStatus)) return "종료됨";
		if ("CHAT".equals(linkStatus) || "OFFERED".equals(linkStatus)) {
			if (!"RECRUIT".equals(reqStatus)) return "종료됨";
			return "CHAT".equals(linkStatus) ? "문의 중" : "제안됨";
		}
		if ("ACCEPTED".equals(linkStatus)) {
			if ("CANCELED".equals(reqStatus)) return "취소됨";
			if ("DONE".equals(reqStatus)) return reviewed ? "후기 완료" : "완료";
			return "진행 중";
		}
		return linkStatus == null ? "" : linkStatus;
	}

	/** 이름 가운데를 가린다. 김철수 → 김○○ */
	public static String maskName(String name) {
		if (name == null || name.length() == 0) return "";
		StringBuilder sb = new StringBuilder();
		sb.append(name.charAt(0));
		for (int i = 1; i < name.length(); i++) sb.append("○");
		return sb.toString();
	}

	/** 제안의 "버전" — 수락하는 사람이 본 제안과 지금 제안이 같은지 비교하는 표식 */
	public static String offerVersion(CareLinkBean l) {
		if (l == null) return "";
		return (l.getOfferDate() == null ? "" : l.getOfferDate()) + "|" + (l.getOfferStart() == null ? "" : l.getOfferStart())
		     + "|" + (l.getOfferEnd() == null ? "" : l.getOfferEnd()) + "|" + l.getOfferPay();
	}

	/** 메시지에 전화번호 모양이 들어 있는지 (매칭 확정 전에는 연락처를 주고받을 수 없다, MAT-06) */
	public static boolean hasContact(String text) {
		if (text == null) return false;
		return java.util.regex.Pattern.compile("(01[016789][-.\\s]?\\d{3,4}[-.\\s]?\\d{4})|(\\d{7,11})")
		       .matcher(text.replaceAll("[-\\s]", "")).find();
	}

	/** 확정된 연결 한 건 (요청서의 ACCEPTED 연결). 없으면 null */
	public CareLinkBean getAcceptedLink(int requestNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		CareLinkBean bean = null;
		try {
			con = pool.getConnection();
			sql = "select link_no from care_link where request_no = ? and status = 'ACCEPTED' order by 1 desc limit 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();
			if (rs.next()) bean = getLink(rs.getInt(1));
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/** 지금 취소할 수 있는지 — 확정(MATCHED)이고 계약 종료일이 지나지 않았을 때 */
	public boolean canCancel(int requestNo) {
		CareRequestBean q = getRequest(requestNo);
		CareLinkBean l = getAcceptedLink(requestNo);
		if (q == null || l == null || !"MATCHED".equals(q.getStatus())) return false;
		String end = l.getOfferEnd();
		return end == null || end.length() < 10 || end.substring(0, 10).compareTo(java.time.LocalDate.now().toString()) >= 0;
	}

	/** 지금 완료할 수 있는지 — 확정(MATCHED)이고 계약 종료일이 지났을 때 */
	public boolean canComplete(int requestNo) {
		CareRequestBean q = getRequest(requestNo);
		CareLinkBean l = getAcceptedLink(requestNo);
		if (q == null || l == null || !"MATCHED".equals(q.getStatus())) return false;
		String today = java.time.LocalDate.now().toString();
		String end = l.getOfferEnd();
		if (end != null && end.length() >= 10) return end.substring(0, 10).compareTo(today) < 0;
		/* 종료일이 없는 건(끝을 정하지 않은 정기 돌봄)은 돌봄이 시작된 뒤에만 완료할 수 있다.
		   시작일도 없는 아주 옛 건만 제한하지 않는다 (completeCare 의 where 절과 같은 기준) */
		String start = l.getOfferStart();
		return start == null || start.length() < 10 || start.substring(0, 10).compareTo(today) <= 0;
	}

	/**
	 * 보낸 제안을 고칠 수 있는지 — 제안됨(OFFERED) 상태이고, 내가 그 제안을 보낸 돌보미이고, 요청서가 모집 중일 때
	 * (돌봄 요청은 보호자가 보낸 것이라 여기서는 다루지 않는다)
	 */
	public boolean checkOfferEdit(int linkNo, String caregiverId) {
		CareLinkBean l = getLink(linkNo);
		if (l == null || !"OFFERED".equals(l.getStatus()) || !l.getCaregiverId().equals(caregiverId)) return false;
		CareRequestBean q = getRequest(l.getRequestNo());
		return q != null && "RECRUIT".equals(q.getStatus()) && caregiverId.equals(getOfferer(linkNo));
	}

	/**
	 * 보낸 제안을 고친다. 수락하기 전까지는 기간·금액·메시지를 바꿀 수 있고, 요청서는 그대로다.
	 * 고치면 제안 시각이 새로 정해져 "버전" 이 바뀌므로, 옛 제안을 보고 있던 상대의 수락은 거부된다.
	 * 대화방에 "[제안] 수정됨" 안내 메시지를 남기고 받는 쪽에 알린다.
	 */
	public void updateOffer(int linkNo, String caregiverId, String offerStart, String offerEnd, int offerPay, String offerMsg) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		if (!checkOfferEdit(linkNo, caregiverId)) return;
		try {
			con = pool.getConnection();
			con.setAutoCommit(false);

			sql = "update care_link set offer_start = ?, offer_end = ?, offer_pay = ?, offer_msg = ?, offer_date = now()"
			    + " where link_no = ? and caregiver_id = ? and status = 'OFFERED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, offerStart);
			pstmt.setString(2, offerEnd);
			pstmt.setInt(3, offerPay);
			pstmt.setString(4, offerMsg);
			pstmt.setInt(5, linkNo);
			pstmt.setString(6, caregiverId);
			if (pstmt.executeUpdate() == 0) { con.rollback(); return; }
			pstmt.close();

			String summary = MARK_OFFER + "수정됨 · " + offerStart + (offerEnd == null ? " 부터" : " ~ " + offerEnd) + " · "
			    + (offerPay > 0 ? "시간당 " + String.format("%,d", offerPay) + "원" : "금액 협의")
			    + ((offerMsg != null && !"".equals(offerMsg)) ? "\n" + offerMsg : "");
			if (summary.length() > 1000) summary = summary.substring(0, 1000);
			sql = "insert into chat_message (link_no, sender_id, content, read_yn, reg_date) values (?, ?, ?, 'N', now())";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, caregiverId);
			pstmt.setString(3, summary);
			pstmt.executeUpdate();
			pstmt.close();

			sql = "select r.member_id from care_link l join care_request r on r.request_no = l.request_no where l.link_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				insertAlarm(con, rs.getString(1), "MATCH", "받은 제안이 수정되었습니다. 바뀐 내용을 확인해 주세요.", "/care/chat.jsp?link_no=" + linkNo);
			}
			con.commit();
		} catch (Exception e) {
			if (con != null) { try { con.rollback(); } catch (Exception ex) {} }
			e.printStackTrace();
		} finally {
			if (con != null) { try { con.setAutoCommit(true); } catch (Exception ex) {} }
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/**
	 * 보낸 돌봄 요청을 고칠 수 있는지 — 제안됨(OFFERED) 상태이고, 내가 그 요청을 보낸 보호자(요청서를 쓴 사람)이고, 요청서가 모집 중일 때
	 * (돌보미가 보낸 제안은 checkOfferEdit 가 다룬다)
	 */
	public boolean checkRequestEdit(int linkNo, String guardianId) {
		CareLinkBean l = getLink(linkNo);
		if (l == null || guardianId == null || !"OFFERED".equals(l.getStatus())) return false;
		CareRequestBean q = getRequest(l.getRequestNo());
		return q != null && "RECRUIT".equals(q.getStatus()) && guardianId.equals(q.getMemberId())
		    && guardianId.equals(getOfferer(linkNo));
	}

	/**
	 * 보낸 돌봄 요청을 고친다. 수락하기 전까지는 금액·메시지를 바꿀 수 있다. 기간은 보낼 때 정한 그대로다.
	 * 고치면 제안 시각이 새로 정해져 "버전" 이 바뀌므로, 옛 요청을 보고 있던 돌보미의 수락은 거부된다.
	 * 대화방에 "[돌봄 요청] 수정됨" 안내 메시지를 남기고 돌보미에게 알린다 (updateOffer 의 보호자 쪽이다).
	 */
	public void updateRequestSend(int linkNo, String guardianId, int offerPay, String offerMsg) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		if (!checkRequestEdit(linkNo, guardianId)) return;
		try {
			con = pool.getConnection();
			con.setAutoCommit(false);

			sql = "update care_link set offer_pay = ?, offer_msg = ?, offer_date = now()"
			    + " where link_no = ? and status = 'OFFERED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, offerPay);
			pstmt.setString(2, offerMsg);
			pstmt.setInt(3, linkNo);
			if (pstmt.executeUpdate() == 0) { con.rollback(); return; }
			pstmt.close();

			sql = "select offer_start, offer_end, caregiver_id from care_link where link_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();
			if (!rs.next()) { con.rollback(); return; }
			String offerStart = rs.getString(1);
			String offerEnd = rs.getString(2);
			String caregiverId = rs.getString(3);
			rs.close();
			pstmt.close();

			String summary = MARK_REQUEST + "수정됨 · "
			    + (offerStart == null ? "" : offerStart + (offerEnd == null ? " 부터" : " ~ " + offerEnd) + " · ")
			    + (offerPay > 0 ? "시간당 " + String.format("%,d", offerPay) + "원" : "금액 협의")
			    + ((offerMsg != null && !"".equals(offerMsg)) ? "\n" + offerMsg : "");
			if (summary.length() > 1000) summary = summary.substring(0, 1000);
			sql = "insert into chat_message (link_no, sender_id, content, read_yn, reg_date) values (?, ?, ?, 'N', now())";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, guardianId);
			pstmt.setString(3, summary);
			pstmt.executeUpdate();
			pstmt.close();

			insertAlarm(con, caregiverId, "MATCH", "받은 돌봄 요청이 수정되었습니다. 바뀐 내용을 확인해 주세요.", "/care/chat.jsp?link_no=" + linkNo);
			con.commit();
		} catch (Exception e) {
			if (con != null) { try { con.rollback(); } catch (Exception ex) {} }
			e.printStackTrace();
		} finally {
			if (con != null) { try { con.setAutoCommit(true); } catch (Exception ex) {} }
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/** 계약 종료일이 지났는데 아직 완료를 확인하지 않은 확정 매칭 수 (보호자 쪽) */
	public int countContractEnded(String guardianId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int cnt = 0;
		try {
			con = pool.getConnection();
			sql = "select count(*) from care_link l join care_request r on r.request_no = l.request_no"
			    + " where r.member_id = ? and r.status = 'MATCHED' and l.status = 'ACCEPTED'"
			    + "   and l.offer_end is not null and l.offer_end < curdate()";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, guardianId);
			rs = pstmt.executeQuery();
			if (rs.next()) cnt = rs.getInt(1);
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return cnt;
	}

	/**
	 * 계약 종료일이 지난 확정 매칭의 보호자에게 "완료를 확인해 주세요" 알림을 한 번만 보낸다.
	 * 완료는 보호자가 직접 확인하는 것이라(MAT-12) 자동으로 바꾸지 않는다. 대화방 목록·매칭 상세를 열 때 부른다.
	 */
	public void notifyContractEnded(String guardianId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;
		try {
			con = pool.getConnection();
			sql = "insert into alarm (member_id, alarm_kind, content, link_url, read_yn, reg_date)"
			    + " select r.member_id, 'MATCH', '돌봄 기간이 끝났습니다. 매칭 상세에서 완료를 확인하고 후기를 남겨 주세요.',"
			    + "        concat('/care/matchDetail.jsp?link_no=', l.link_no), 'N', now()"
			    + "   from care_link l join care_request r on r.request_no = l.request_no"
			    + "  where r.member_id = ? and r.status = 'MATCHED' and l.status = 'ACCEPTED'"
			    + "    and l.offer_end is not null and l.offer_end < curdate()"
			    + "    and not exists (select 1 from alarm a where a.member_id = r.member_id"
			    + "                     and a.link_url = concat('/care/matchDetail.jsp?link_no=', l.link_no)"
			    + "                     and a.content like '%완료를 확인%')";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, guardianId);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
}
