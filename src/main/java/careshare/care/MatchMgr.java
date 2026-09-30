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
	 */
	private void insertAlarm(Connection con, String memberId, String kind, String content, String linkUrl) throws Exception {
		PreparedStatement pstmt = null;
		String sql = "insert into alarm (member_id, alarm_kind, content, link_url, read_yn, reg_date)"
		           + " values (?, ?, ?, ?, 'N', now())";
		try {
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, kind);
			pstmt.setString(3, content);
			pstmt.setString(4, linkUrl);
			pstmt.executeUpdate();
		} finally {
			if (pstmt != null) pstmt.close();
		}
	}

	/**
	 * 매칭 신뢰 등급 재산정 (TRS-02)
	 * 우수: 완료 5회 이상, 확정 후 취소 0회
	 * 주의: 확정 후 취소 1~2회
	 * 제한: 확정 후 취소 3회 이상
	 * 일반: 기본
	 */
	public void updateMatchGrade(Connection con, String memberId) {
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			// 확정 후 취소 건수 조회 (matched_date 가 있는 상태에서 CANCELED 된 건)
			sql = "select count(*)"
			    + "  from care_request"
			    + " where (member_id = ? or caregiver_id = ?) and status = 'CANCELED' and matched_date is not null";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, memberId);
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
			pstmt.executeUpdate();
			pstmt.close();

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
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();

			// 1. 연결 정보 및 요청서 조회
			sql = "select l.request_no, l.caregiver_id, l.offer_start, l.offer_end, l.offer_pay, r.member_id as client_id"
			    + "  from care_link l"
			    + "  join care_request r on l.request_no = r.request_no"
			    + " where l.link_no = ? and l.status = 'OFFERED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			rs = pstmt.executeQuery();

			int requestNo = 0;
			String caregiverId = null;
			String offerStart = null;
			String offerEnd = null;
			int offerPay = 0;
			String clientId = null;

			if (rs.next()) {
				requestNo = rs.getInt(1);
				caregiverId = rs.getString(2);
				offerStart = rs.getString(3);
				offerEnd = rs.getString(4);
				offerPay = rs.getInt(5);
				clientId = rs.getString(6);
			}
			rs.close();
			pstmt.close();

			// 보호자 본인만 수락 가능
			if (requestNo == 0 || clientId == null || !clientId.equals(memberId)) return;

			// 2. 해당 연결 ACCEPTED 변경
			sql = "update care_link set status = 'ACCEPTED', reply_date = now() where link_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.executeUpdate();
			pstmt.close();

			// 3. 탈락된 다른 돌보미들 조회 후 알림 생성 & CLOSED 처리
			sql = "select link_no, caregiver_id from care_link where request_no = ? and link_no != ? and status in ('CHAT', 'OFFERED')";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setInt(2, linkNo);
			rs = pstmt.executeQuery();
			Vector<String> otherCaregivers = new Vector<String>();
			while (rs.next()) {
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

			for (String otherId : otherCaregivers) {
				insertAlarm(con, otherId, "대화 종료", "문의/제안을 진행하던 요청서(#" + requestNo + ")가 다른 돌보미와 매칭이 확정되어 대화가 종료되었습니다.", "/care/chat.jsp?link_no=" + linkNo);
			}

			// 4. 요청서 MATCHED 처리
			sql = "update care_request"
			    + "   set status = 'MATCHED', caregiver_id = ?, matched_date = now(),"
			    + "       start_date = coalesce(?, start_date), end_date = coalesce(?, end_date),"
			    + "       pay = case when ? > 0 then ? else pay end"
			    + " where request_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			pstmt.setString(2, offerStart);
			pstmt.setString(3, offerEnd);
			pstmt.setInt(4, offerPay);
			pstmt.setInt(5, offerPay);
			pstmt.setInt(6, requestNo);
			pstmt.executeUpdate();
			pstmt.close();

			// 5. 돌보미의 게시 중인 구직 공고 마감 (MAT-10)
			sql = "update job_post set status = 'CLOSED' where member_id = ? and status = 'OPEN'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			pstmt.executeUpdate();
			pstmt.close();

			// 6. 추천 결과 삭제
			sql = "delete from recommend where request_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.executeUpdate();
			pstmt.close();

			// 7. 양측 매칭 확정 알림 생성 (NTF-02)
			insertAlarm(con, clientId, "매칭 확정", "돌봄 매칭이 확정되었습니다. 상대방의 실명과 연락처를 확인해 보세요.", "/care/matchDetail.jsp?link_no=" + linkNo);
			insertAlarm(con, caregiverId, "매칭 확정", "보호자가 제안을 수락하여 매칭이 확정되었습니다.", "/care/matchDetail.jsp?link_no=" + linkNo);

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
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
			sql = "update care_link l"
			    + "  join care_request r on l.request_no = r.request_no"
			    + "   set l.status = 'REJECTED', l.reply_date = now()"
			    + " where l.link_no = ? and r.member_id = ? and l.status = 'OFFERED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, linkNo);
			pstmt.setString(2, memberId);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 확정 매칭 취소 (MAT-11, TRS-02, NTF-02)
	 */
	public void cancelMatch(int requestNo, String memberId, String cancelReason) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();

			// 상대방 확인
			sql = "select member_id, caregiver_id from care_request where request_no = ? and status = 'MATCHED'";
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

			// 1. 요청서 상태 변경 (취소)
			sql = "update care_request set status = 'CANCELED', cancel_reason = ? where request_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, cancelReason);
			pstmt.setInt(2, requestNo);
			pstmt.executeUpdate();
			pstmt.close();

			// 2. 취소자 매칭 신뢰 등급 재산정 (TRS-02)
			updateMatchGrade(con, memberId);

			// 3. 상대방에게 취소 알림 발송 (NTF-02)
			String partnerId = memberId.equals(clientId) ? caregiverId : clientId;
			insertAlarm(con, partnerId, "매칭 취소", "확정되었던 돌봄 매칭(#" + requestNo + ")이 취소되었습니다. 사유: " + cancelReason, "/care/matchDetail.jsp?request_no=" + requestNo);

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/**
	 * 돌봄 완료 처리 (MAT-12, TRS-02, NTF-02)
	 */
	public void completeCare(int requestNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();

			// 1. 대상 조회
			sql = "select caregiver_id, member_id from care_request where request_no = ? and member_id = ? and status = 'MATCHED'";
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

			// 2. 상태 DONE 변경
			sql = "update care_request set status = 'DONE', done_date = now() where request_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.executeUpdate();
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
			insertAlarm(con, clientId, "후기 작성 요청", "돌봄이 완료되었습니다. 돌보미에 대한 솔직한 후기를 남겨주세요.", "/care/matchDetail.jsp?request_no=" + requestNo);

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/**
	 * 돌보미 후기 및 평점 등록 (MAT-13)
	 */
	public void insertReview(int requestNo, String memberId, int rating, String review) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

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
			sql = "update care_request set rating = ?, review = ?, review_date = now() where request_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, rating);
			pstmt.setString(2, review);
			pstmt.setInt(3, requestNo);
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

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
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
}