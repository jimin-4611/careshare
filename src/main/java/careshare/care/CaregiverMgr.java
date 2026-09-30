package careshare.care;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

import careshare.common.DBConnectionMgr;
import careshare.common.UploadFileBean;

/**
 * 돌보미 관리 — 케어 ② 담당
 * 
 * 대상 테이블: caregiver, caregiver_option, upload_file, care_request
 * 기능 코드: CGV-01, CGV-02, CGV-03, CGV-05, STA-03
 */
public class CaregiverMgr {

	private DBConnectionMgr pool;

	public CaregiverMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/**
	 * 돌보미 등록 (CGV-01)
	 * caregiver, caregiver_option, upload_file 테이블에 트랜잭션으로 한 번에 인서트한다.
	 */
	public void insertCaregiver(CaregiverBean bean, Vector<CaregiverOptionBean> optList, Vector<UploadFileBean> fileList) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			con.setAutoCommit(false); // 트랜잭션 시작

			// 1) caregiver 본 테이블 인서트
			sql = "insert into caregiver ("
			    + "  member_id, gender, age_range, career_year, career_text, intro,"
			    + "  day_bit, start_time, end_time, pay, pay_nego, approve_status, active_yn, reg_date"
			    + ") values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'PENDING', 'Y', now())";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1,  bean.getMemberId());
			pstmt.setString(2,  bean.getGender());
			pstmt.setString(3,  bean.getAgeRange());
			pstmt.setInt(4,     bean.getCareerYear());
			pstmt.setString(5,  bean.getCareerText());
			pstmt.setString(6,  bean.getIntro());
			pstmt.setString(7,  bean.getDayBit());
			pstmt.setString(8,  bean.getStartTime());
			pstmt.setString(9,  bean.getEndTime());
			pstmt.setInt(10,    bean.getPay());
			pstmt.setString(11, bean.getPayNego());
			pstmt.executeUpdate();
			pstmt.close();

			// 2) caregiver_option 선택 항목 인서트 (TARGET, TASK, REGION, CERT, EXP)
			if (optList != null && optList.size() > 0) {
				sql = "insert into caregiver_option (member_id, kind, code_value, tag_code, etc_text, exp_count)"
				    + " values (?, ?, ?, ?, ?, ?)";
				pstmt = con.prepareStatement(sql);
				for (int i = 0; i < optList.size(); i++) {
					CaregiverOptionBean opt = optList.get(i);
					pstmt.setString(1, opt.getMemberId());
					pstmt.setString(2, opt.getKind());
					pstmt.setString(3, opt.getCodeValue());
					pstmt.setString(4, opt.getTagCode());
					pstmt.setString(5, opt.getEtcText());
					pstmt.setInt(6,    opt.getExpCount());
					pstmt.executeUpdate();
				}
				pstmt.close();
			}

			// 3) upload_file 파일 정보 인서트 (PROFILE, CERT)
			if (fileList != null && fileList.size() > 0) {
				sql = "insert into upload_file (use_kind, target_no, origin_name, saved_name, file_size, reg_date)"
				    + " values (?, 0, ?, ?, ?, now())";
				pstmt = con.prepareStatement(sql);
				for (int i = 0; i < fileList.size(); i++) {
					UploadFileBean fBean = fileList.get(i);
					pstmt.setString(1, fBean.getUseKind());
					pstmt.setString(2, fBean.getOriginName());
					pstmt.setString(3, fBean.getSavedName());
					pstmt.setInt(4,    fBean.getFileSize());
					pstmt.executeUpdate();
				}
			}

			con.commit(); // 트랜잭션 커밋
		} catch (Exception e2) {
			if (con != null) {
				try { con.rollback(); } catch (Exception ex) {}
			}
			e2.printStackTrace();
		} finally {
			if (con != null) {
				try { con.setAutoCommit(true); } catch (Exception ex) {}
			}
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 돌보미 기본 프로필 조회 (CGV-02)
	 */
	public CaregiverBean getCaregiver(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		CaregiverBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select member_id, gender, age_range, career_year, career_text, intro,"
			    + "       day_bit, start_time, end_time, pay, pay_nego, approve_status,"
			    + "       reject_reason, active_yn, avg_rating, review_count, match_done_count,"
			    + "       response_rate, answer_pick_count, reg_date"
			    + "  from caregiver"
			    + " where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				bean = new CaregiverBean();
				bean.setMemberId(rs.getString("member_id"));
				bean.setGender(rs.getString("gender"));
				bean.setAgeRange(rs.getString("age_range"));
				bean.setCareerYear(rs.getInt("career_year"));
				bean.setCareerText(rs.getString("career_text"));
				bean.setIntro(rs.getString("intro"));
				bean.setDayBit(rs.getString("day_bit"));
				bean.setStartTime(rs.getString("start_time"));
				bean.setEndTime(rs.getString("end_time"));
				bean.setPay(rs.getInt("pay"));
				bean.setPayNego(rs.getString("pay_nego"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
				bean.setActiveYn(rs.getString("active_yn"));
				bean.setAvgRating(rs.getDouble("avg_rating"));
				bean.setReviewCount(rs.getInt("review_count"));
				bean.setMatchDoneCount(rs.getInt("match_done_count"));
				bean.setResponseRate(rs.getInt("response_rate"));
				bean.setAnswerPickCount(rs.getInt("answer_pick_count"));
				bean.setRegDate(rs.getString("reg_date"));
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/**
	 * 돌보미의 선택 항목 목록 조회 (kind 구분)
	 * kind: TARGET, TASK, REGION, CERT, EXP
	 */
	public Vector<CaregiverOptionBean> listOption(String memberId, String kind) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CaregiverOptionBean> vlist = new Vector<CaregiverOptionBean>();

		try {
			con = pool.getConnection();
			sql = "select option_no, member_id, kind, code_value, tag_code, etc_text, exp_count"
			    + "  from caregiver_option"
			    + " where member_id = ? and kind = ?"
			    + " order by 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, kind);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				CaregiverOptionBean bean = new CaregiverOptionBean();
				bean.setOptionNo(rs.getInt("option_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setKind(rs.getString("kind"));
				bean.setCodeValue(rs.getString("code_value"));
				bean.setTagCode(rs.getString("tag_code"));
				bean.setEtcText(rs.getString("etc_text"));
				bean.setExpCount(rs.getInt("exp_count"));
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
	 * 돌보미 프로필 수정 (CGV-03)
	 */
	public void updateCaregiver(CaregiverBean bean, Vector<CaregiverOptionBean> optList) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			con.setAutoCommit(false);

			// 1) 기본 정보 업데이트
			sql = "update caregiver"
			    + "   set career_year = ?, career_text = ?, intro = ?,"
			    + "       day_bit = ?, start_time = ?, end_time = ?, pay = ?, pay_nego = ?"
			    + " where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1,    bean.getCareerYear());
			pstmt.setString(2, bean.getCareerText());
			pstmt.setString(3, bean.getIntro());
			pstmt.setString(4, bean.getDayBit());
			pstmt.setString(5, bean.getStartTime());
			pstmt.setString(6, bean.getEndTime());
			pstmt.setInt(7,    bean.getPay());
			pstmt.setString(8, bean.getPayNego());
			pstmt.setString(9, bean.getMemberId());
			pstmt.executeUpdate();
			pstmt.close();

			// 2) 기존 옵션 중 EXP(자동 누적)를 제외하고 삭제 후 재등록
			sql = "delete from caregiver_option where member_id = ? and kind != 'EXP'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getMemberId());
			pstmt.executeUpdate();
			pstmt.close();

			// 3) 새로운 옵션 인서트
			if (optList != null && optList.size() > 0) {
				sql = "insert into caregiver_option (member_id, kind, code_value, tag_code, etc_text, exp_count)"
				    + " values (?, ?, ?, ?, ?, ?)";
				pstmt = con.prepareStatement(sql);
				for (int i = 0; i < optList.size(); i++) {
					CaregiverOptionBean opt = optList.get(i);
					if (!"EXP".equals(opt.getKind())) {
						pstmt.setString(1, opt.getMemberId());
						pstmt.setString(2, opt.getKind());
						pstmt.setString(3, opt.getCodeValue());
						pstmt.setString(4, opt.getTagCode());
						pstmt.setString(5, opt.getEtcText());
						pstmt.setInt(6,    opt.getExpCount());
						pstmt.executeUpdate();
					}
				}
			}

			con.commit();
		} catch (Exception e2) {
			if (con != null) {
				try { con.rollback(); } catch (Exception ex) {}
			}
			e2.printStackTrace();
		} finally {
			if (con != null) {
				try { con.setAutoCommit(true); } catch (Exception ex) {}
			}
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 활동 상태 전환 (CGV-05) - Y/N 토글
	 */
	public void updateActiveStatus(String memberId, String activeYn) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update caregiver set active_yn = ? where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, activeYn);
			pstmt.setString(2, memberId);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 돌보미가 받은 후기 목록 조회 (care_request 테이블의 후기 컬럼 조회)
	 * 완료 상태(DONE)이며 평점(rating)이 작성된 건
	 */
	public Vector<CareRequestBean> listReview(String caregiverId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CareRequestBean> vlist = new Vector<CareRequestBean>();

		try {
			con = pool.getConnection();
			sql = "select request_no, member_id, rating, review, review_date"
			    + "  from care_request"
			    + " where caregiver_id = ? and status = 'DONE' and rating is not null"
			    + " order by 5 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				CareRequestBean bean = new CareRequestBean();
				bean.setRequestNo(rs.getInt("request_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setRating(rs.getInt("rating"));
				bean.setReview(rs.getString("review"));
				bean.setReviewDate(rs.getString("review_date"));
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
	 * 특정 보호자와 돌보미 간 매칭 확정 여부 확인 (실명/연락처 공개 여부 판별)
	 */
	public boolean isMatched(String caregiverId, String userId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		boolean flag = false;

		try {
			con = pool.getConnection();
			sql = "select count(*) from care_request"
			    + " where caregiver_id = ? and member_id = ? and status in ('MATCHED', 'DONE')";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			pstmt.setString(2, userId);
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
	 * 돌보미 검색 총 건수 (SCH-05)
	 */
	public int countSearch(String region, String target, String task) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int total = 0;

		try {
			con = pool.getConnection();
			sql = "select count(distinct c.member_id)"
			    + "  from caregiver c"
			    + "  join caregiver_option opt on c.member_id = opt.member_id"
			    + " where c.approve_status = 'APPROVED' and c.active_yn = 'Y'";

			if (region != null && !"".equals(region)) {
				sql += " and c.member_id in (select member_id from caregiver_option where kind='REGION' and code_value = ?)";
			}
			if (target != null && !"".equals(target)) {
				sql += " and c.member_id in (select member_id from caregiver_option where kind='TARGET' and code_value = ?)";
			}
			if (task != null && !"".equals(task)) {
				sql += " and c.member_id in (select member_id from caregiver_option where kind='TASK' and code_value = ?)";
			}

			pstmt = con.prepareStatement(sql);
			int idx = 1;
			if (region != null && !"".equals(region)) pstmt.setString(idx++, region);
			if (target != null && !"".equals(target)) pstmt.setString(idx++, target);
			if (task != null && !"".equals(task))     pstmt.setString(idx++, task);

			rs = pstmt.executeQuery();
			if (rs.next()) {
				total = rs.getInt(1);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return total;
	}

	/**
	 * 돌보미 검색 목록 조회 페이징 (SCH-05)
	 */
	public Vector<CaregiverBean> searchCaregiver(String region, String target, String task, int start, int cnt) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CaregiverBean> vlist = new Vector<CaregiverBean>();

		try {
			con = pool.getConnection();
			sql = "select distinct c.member_id, c.gender, c.age_range, c.career_year,"
			    + "       c.career_text, c.day_bit, c.start_time, c.end_time, c.pay,"
			    + "       c.avg_rating, c.review_count, c.match_done_count, c.reg_date"
			    + "  from caregiver c"
			    + " where c.approve_status = 'APPROVED' and c.active_yn = 'Y'";

			if (region != null && !"".equals(region)) {
				sql += " and c.member_id in (select member_id from caregiver_option where kind='REGION' and code_value = ?)";
			}
			if (target != null && !"".equals(target)) {
				sql += " and c.member_id in (select member_id from caregiver_option where kind='TARGET' and code_value = ?)";
			}
			if (task != null && !"".equals(task)) {
				sql += " and c.member_id in (select member_id from caregiver_option where kind='TASK' and code_value = ?)";
			}

			sql += " order by 10 desc, 12 desc limit ?, ?"; // 평점순, 매칭완료순
			pstmt = con.prepareStatement(sql);

			int idx = 1;
			if (region != null && !"".equals(region)) pstmt.setString(idx++, region);
			if (target != null && !"".equals(target)) pstmt.setString(idx++, target);
			if (task != null && !"".equals(task))     pstmt.setString(idx++, task);
			pstmt.setInt(idx++, start);
			pstmt.setInt(idx++, cnt);

			rs = pstmt.executeQuery();
			while (rs.next()) {
				CaregiverBean bean = new CaregiverBean();
				bean.setMemberId(rs.getString("member_id"));
				bean.setGender(rs.getString("gender"));
				bean.setAgeRange(rs.getString("age_range"));
				bean.setCareerYear(rs.getInt("career_year"));
				bean.setCareerText(rs.getString("career_text"));
				bean.setDayBit(rs.getString("day_bit"));
				bean.setStartTime(rs.getString("start_time"));
				bean.setEndTime(rs.getString("end_time"));
				bean.setPay(rs.getInt("pay"));
				bean.setAvgRating(rs.getDouble("avg_rating"));
				bean.setReviewCount(rs.getInt("review_count"));
				bean.setMatchDoneCount(rs.getInt("match_done_count"));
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
	
	/**
	 * 돌보미 회원 이름 및 기본 회원정보 조회
	 */
	public careshare.common.MemberBean getMember(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		careshare.common.MemberBean bean = null;
		try {
			con = pool.getConnection();
			String sql = "select member_id, name, phone, gu, match_grade from member where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				bean = new careshare.common.MemberBean();
				bean.setMemberId(rs.getString(1));
				bean.setName(rs.getString(2));
				bean.setPhone(rs.getString(3));
				bean.setGu(rs.getString(4));
				bean.setMatchGrade(rs.getString(5));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/**
	 * 돌보미의 최신 구직 공고 1건 조회 (OPEN 상태)
	 */
	public JobPostBean getActiveJobPost(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		JobPostBean bean = null;
		try {
			con = pool.getConnection();
			String sql = "select post_no, member_id, start_date, end_date, day_bit, start_time, end_time,"
			           + " care_type, care_type_etc, pay, pay_nego, intro, status, reg_date"
			           + " from job_post where member_id = ? and status = 'OPEN' order by post_no desc limit 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				bean = new JobPostBean();
				bean.setPostNo(rs.getInt(1));
				bean.setMemberId(rs.getString(2));
				bean.setStartDate(rs.getString(3));
				bean.setEndDate(rs.getString(4));
				bean.setDayBit(rs.getString(5));
				bean.setStartTime(rs.getString(6));
				bean.setEndTime(rs.getString(7));
				bean.setCareType(rs.getString(8));
				bean.setCareTypeEtc(rs.getString(9));
				bean.setPay(rs.getInt(10));
				bean.setPayNego(rs.getString(11));
				bean.setIntro(rs.getString(12));
				bean.setStatus(rs.getString(13));
				bean.setRegDate(rs.getString(14));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/**
	 * 특정 요청서에 대한 돌보미 추천 이유 조회
	 */
	public String getRecommendReason(int requestNo, String caregiverId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String reason = null;
		try {
			con = pool.getConnection();
			String sql = "select reason from recommend where request_no = ? and caregiver_id = ? limit 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.setString(2, caregiverId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				reason = rs.getString(1);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return reason;
	}
}