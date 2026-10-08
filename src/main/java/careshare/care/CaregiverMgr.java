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
	 * 승인 상태는 PENDING 으로 들어가며, 관리자가 승인하기 전에는 추천·검색에 나오지 않는다.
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

			// 2) caregiver_option 선택 항목 (TARGET, TASK, REGION, CERT, EXP)
			insertOptions(con, optList);

			// 3) upload_file 파일 정보 (PROFILE, CERT)
			insertFiles(con, bean.getMemberId(), fileList);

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
	 * 반려된 돌보미의 재신청 (CGV-01)
	 * 반려(REJECTED) 상태인 본인 행만 고친다. 내용을 다시 저장하고 승인 상태를 PENDING 으로 되돌린다.
	 * 선택 항목은 전부 지우고 새로 넣는다 (반려된 사람은 아직 매칭이 없어 EXP 누적분이 없다).
	 */
	public void reapplyCaregiver(CaregiverBean bean, Vector<CaregiverOptionBean> optList, Vector<UploadFileBean> fileList) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			con.setAutoCommit(false);

			sql = "update caregiver"
			    + "   set gender = ?, age_range = ?, career_year = ?, career_text = ?, intro = ?,"
			    + "       day_bit = ?, start_time = ?, end_time = ?, pay = ?, pay_nego = ?,"
			    + "       approve_status = 'PENDING', reject_reason = null, active_yn = 'Y'"
			    + " where member_id = ? and approve_status = 'REJECTED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1,  bean.getGender());
			pstmt.setString(2,  bean.getAgeRange());
			pstmt.setInt(3,     bean.getCareerYear());
			pstmt.setString(4,  bean.getCareerText());
			pstmt.setString(5,  bean.getIntro());
			pstmt.setString(6,  bean.getDayBit());
			pstmt.setString(7,  bean.getStartTime());
			pstmt.setString(8,  bean.getEndTime());
			pstmt.setInt(9,     bean.getPay());
			pstmt.setString(10, bean.getPayNego());
			pstmt.setString(11, bean.getMemberId());
			int updated = pstmt.executeUpdate();
			pstmt.close();

			if (updated == 0) {          // 반려 상태가 아니면 아무것도 바꾸지 않는다
				con.rollback();
				return;
			}

			sql = "delete from caregiver_option where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getMemberId());
			pstmt.executeUpdate();
			pstmt.close();

			insertOptions(con, optList);
			insertFiles(con, bean.getMemberId(), fileList);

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

	/** caregiver_option 여러 줄 저장. 트랜잭션 안에서 부르므로 커넥션은 받아서 쓴다 */
	private void insertOptions(Connection con, Vector<CaregiverOptionBean> optList) throws Exception {
		if (optList == null || optList.size() == 0) return;
		PreparedStatement pstmt = null;
		String sql = "insert into caregiver_option (member_id, kind, code_value, tag_code, etc_text, exp_count)"
		           + " values (?, ?, ?, ?, ?, ?)";
		try {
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
		} finally {
			if (pstmt != null) pstmt.close();
		}
	}

	/** upload_file 여러 줄 저장. 회원에 붙는 파일(PROFILE·CERT)이라 target_no 는 비우고 member_id 에 주인을 적는다 */
	private void insertFiles(Connection con, String memberId, Vector<UploadFileBean> fileList) throws Exception {
		if (fileList == null || fileList.size() == 0) return;
		PreparedStatement pstmt = null;
		String sql = "insert into upload_file (use_kind, member_id, origin_name, saved_name, file_size, reg_date)"
		           + " values (?, ?, ?, ?, ?, now())";
		try {
			pstmt = con.prepareStatement(sql);
			for (int i = 0; i < fileList.size(); i++) {
				UploadFileBean fBean = fileList.get(i);
				pstmt.setString(1, fBean.getUseKind());
				pstmt.setString(2, memberId);
				pstmt.setString(3, fBean.getOriginName());
				pstmt.setString(4, fBean.getSavedName());
				pstmt.setInt(5,    fBean.getFileSize());
				pstmt.executeUpdate();
			}
		} finally {
			if (pstmt != null) pstmt.close();
		}
	}

	/**
	 * 프로필 사진 주소. 돌보미가 직접 올린 사진이 있으면 그것(/file 서블릿),
	 * 없으면 member.profile_img 의 파일(webapp/img/profile 아래), 그것도 없으면 null 이다.
	 * null 이면 화면에서 이름 첫 글자를 보여 준다. ctx 는 request.getContextPath() 이다.
	 */
	public String getPhotoSrc(String ctx, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String src = null;

		try {
			con = pool.getConnection();
			sql = "select (select u.saved_name from upload_file u"
			    + "         where u.use_kind = 'PROFILE' and u.member_id = m.member_id"
			    + "         order by u.file_no desc limit 1) as up, m.profile_img"
			    + "  from member m where m.member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				String up  = rs.getString(1);
				String img = rs.getString(2);
				if (up != null && up.length() > 0) {
					src = ctx + "/file?kind=PROFILE&name=" + java.net.URLEncoder.encode(up, "UTF-8");
				} else if (img != null && img.length() > 0) {
					src = ctx + "/img/profile/" + img;
				}
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return src;
	}

	/**
	 * 돌보미 승인·반려 (ADM-02) — 관리자 화면(쉐어 ①)이 부른다.
	 * status : APPROVED / REJECTED. 반려에는 사유가 있어야 한다.
	 * 처음 등록·재신청으로 승인 대기(PENDING)인 행만 바뀐다. 바뀌면 그 돌보미에게 알림을 만들고,
	 * 추천 결과가 달라지므로 관련 요청서의 추천을 다시 계산한다 (5장 "추천 다시 계산").
	 */
	public void updateApprove(String memberId, String status, String rejectReason) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		if (!"APPROVED".equals(status) && !"REJECTED".equals(status)) return;
		if ("REJECTED".equals(status) && (rejectReason == null || "".equals(rejectReason.trim()))) return;

		int changed = 0;
		try {
			con = pool.getConnection();
			sql = "update caregiver set approve_status = ?, reject_reason = ?"
			    + " where member_id = ? and approve_status = 'PENDING'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, status);
			pstmt.setString(2, "REJECTED".equals(status) ? rejectReason.trim() : null);
			pstmt.setString(3, memberId);
			changed = pstmt.executeUpdate();
			pstmt.close();

			if (changed > 0) {
				sql = "insert into alarm (member_id, alarm_kind, content, link_url, read_yn, reg_date)"
				    + " values (?, 'MATCH', ?, '/care/caregiverMypage.jsp', 'N', now())";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, memberId);
				pstmt.setString(2, "APPROVED".equals(status)
				    ? "돌보미 등록이 승인되었습니다. 이제 추천과 검색에 나옵니다."
				    : "돌보미 등록이 반려되었습니다. 사유 : " + rejectReason.trim());
				pstmt.executeUpdate();
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}

		if (changed > 0) {
			RecommendMgr rec = new RecommendMgr();
			Vector<Integer> nos = listRecalcRequestNo(memberId);
			for (int i = 0; i < nos.size(); i++) rec.makeRecommend(nos.get(i).intValue());
		}
	}

	/** 프로필을 고칠 때 새로 올린 파일만 upload_file 에 더한다 (CGV-03) */
	public void insertUploadFiles(String memberId, Vector<UploadFileBean> fileList) {
		Connection con = null;
		PreparedStatement pstmt = null;

		if (fileList == null || fileList.size() == 0) return;
		try {
			con = pool.getConnection();
			insertFiles(con, memberId, fileList);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 그 돌보미가 올린 파일이 이미 있는지 (재신청 때 자격증 사본을 다시 안 올려도 되는지 판단)
	 * useKind : PROFILE / CERT. upload_file.member_id 로 찾는다.
	 */
	public boolean hasFile(String memberId, String useKind) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		boolean flag = false;

		try {
			con = pool.getConnection();
			sql = "select count(*) from upload_file where use_kind = ? and member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, useKind);
			pstmt.setString(2, memberId);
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
			sql = "select r.request_no, r.member_id, m.name, r.rating, r.review, r.review_date, m.status"
			    + "  from care_request r join member m on r.member_id = m.member_id"
			    + " where r.caregiver_id = ? and r.status = 'DONE' and r.rating is not null"
			    + " order by 6 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, caregiverId);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				CareRequestBean bean = new CareRequestBean();
				bean.setRequestNo(rs.getInt("request_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setWriterName(rs.getString("name"));
					bean.setWriterStatus(rs.getString("status"));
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
			String sql = "select member_id, name, phone, gu, match_grade, profile_img, status from member where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				bean = new careshare.common.MemberBean();
				bean.setStatus(rs.getString(7));
				bean.setMemberId(rs.getString(1));
				bean.setName(rs.getString(2));
				bean.setPhone(rs.getString(3));
				bean.setGu(rs.getString(4));
				bean.setMatchGrade(rs.getString(5));
				bean.setProfileImg(rs.getString(6));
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

	/* ═══════════════════════════════════════════════════════════════
	   돌보미 검색 (SCH-05) — 화면 6-1
	   승인 완료 · 활동 중 · 정상 회원 · 제한 등급 제외인 돌보미만 나온다.
	   같은 종류 안(대상끼리, 업무끼리, 요일끼리)에서는 하나라도 맞으면 나오고,
	   종류가 다른 조건은 모두 맞아야 한다.
	   ═══════════════════════════════════════════════════════════════ */

	/** 검색 조건 where 절. 값은 params 에 순서대로 담고, 요일 번호는 0~6 만 걸러서 숫자로 붙인다 */
	private String whereSearch(String region, String[] targets, String[] tasks, String[] days, String exp, java.util.List<String> params) {
		String w = " from caregiver c join member m on m.member_id = c.member_id"
		         + " where c.approve_status = 'APPROVED' and c.active_yn = 'Y'"
		         + "   and m.status = 'ACTIVE' and m.match_grade != 'LIMITED'";
		if (region != null && !"".equals(region)) {
			w += " and exists (select 1 from caregiver_option o where o.member_id = c.member_id"
			   + "              and o.kind = 'REGION' and o.code_value = ?)";
			params.add(region);
		}
		w += whereIn("TARGET", targets, params);
		w += whereIn("TASK", tasks, params);
		if (exp != null && !"".equals(exp)) {                        // 경험 상황 태그 (EXP 는 tag_code 로 저장돼 있다)
			w += " and exists (select 1 from caregiver_option o where o.member_id = c.member_id"
			   + "              and o.kind = 'EXP' and o.tag_code = ?)";
			params.add(exp);
		}
		if (days != null && days.length > 0) {
			String or = "";
			for (int i = 0; i < days.length; i++) {
				try {
					int d = Integer.parseInt(days[i]);
					if (d >= 0 && d <= 6) or += (or.length() > 0 ? " or " : "") + "substring(c.day_bit, " + (d + 1) + ", 1) = '1'";
				} catch (Exception e) {}
			}
			if (or.length() > 0) w += " and (" + or + ")";
		}
		return w;
	}

	private String whereIn(String kind, String[] values, java.util.List<String> params) {
		if (values == null || values.length == 0) return "";
		String marks = "";
		for (int i = 0; i < values.length; i++) {
			marks += (i > 0 ? ", " : "") + "?";
			params.add(values[i]);
		}
		return " and exists (select 1 from caregiver_option o where o.member_id = c.member_id"
		     + "              and o.kind = '" + kind + "' and o.code_value in (" + marks + "))";
	}

	/** 검색된 돌보미 수 */
	public int countList(String region, String[] targets, String[] tasks, String[] days, String exp) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int total = 0;

		try {
			con = pool.getConnection();
			java.util.List<String> params = new java.util.ArrayList<String>();
			sql = "select count(*)" + whereSearch(region, targets, tasks, days, exp, params);
			pstmt = con.prepareStatement(sql);
			for (int i = 0; i < params.size(); i++) pstmt.setString(i + 1, params.get(i));
			rs = pstmt.executeQuery();
			if (rs.next()) total = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return total;
	}

	/**
	 * 검색된 돌보미 한 쪽. sort : rating(평점 순) / career(경력 순) / pay(금액 낮은 순)
	 * 금액을 적지 않은 돌보미(협의)는 금액 순에서 맨 뒤로 보낸다.
	 */
	public Vector<CaregiverBean> listSearch(String region, String[] targets, String[] tasks, String[] days, String exp,
	                                        String sort, int start, int cnt) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CaregiverBean> vlist = new Vector<CaregiverBean>();

		try {
			con = pool.getConnection();
			java.util.List<String> params = new java.util.ArrayList<String>();
			sql = "select c.member_id, c.gender, c.age_range, c.career_year, c.career_text, c.day_bit,"
			    + "       c.start_time, c.end_time, c.pay, c.avg_rating, c.review_count, c.match_done_count,"
			    + "       c.reg_date, (c.pay = 0) as no_pay"
			    + whereSearch(region, targets, tasks, days, exp, params);
			if ("career".equals(sort))    sql += " order by 4 desc, 10 desc, 12 desc";
			else if ("pay".equals(sort))  sql += " order by 14, 9, 10 desc";
			else                          sql += " order by 10 desc, 11 desc, 12 desc";
			sql += " limit ?, ?";

			pstmt = con.prepareStatement(sql);
			int idx = 1;
			for (int i = 0; i < params.size(); i++) pstmt.setString(idx++, params.get(i));
			pstmt.setInt(idx++, start);
			pstmt.setInt(idx++, cnt);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				CaregiverBean bean = new CaregiverBean();
				bean.setMemberId(rs.getString(1));
				bean.setGender(rs.getString(2));
				bean.setAgeRange(rs.getString(3));
				bean.setCareerYear(rs.getInt(4));
				bean.setCareerText(rs.getString(5));
				bean.setDayBit(rs.getString(6));
				bean.setStartTime(rs.getString(7));
				bean.setEndTime(rs.getString(8));
				bean.setPay(rs.getInt(9));
				bean.setAvgRating(rs.getDouble(10));
				bean.setReviewCount(rs.getInt(11));
				bean.setMatchDoneCount(rs.getInt(12));
				bean.setRegDate(rs.getString(13));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/* ═══════════════════════════════════════════════════════════════
	   돌보미 마이페이지 (MYP-10) — 화면 9-1
	   tab : link(진행 중 매칭) / wait(문의·제안) / done(완료·취소)
	   상대 보호자의 이름은 매칭이 확정(ACCEPTED)되기 전에는 성만 보여 준다.
	   CareLinkBean.caregiverName 에 "상대 보호자 이름" 이 들어간다.
	   ═══════════════════════════════════════════════════════════════ */

	private String whereLink(String tab) {
		if ("wait".equals(tab)) return " and l.status in ('CHAT', 'OFFERED') and r.status = 'RECRUIT'";
		if ("done".equals(tab)) return " and l.status = 'ACCEPTED' and r.status in ('DONE', 'CANCELED')";
		return " and l.status = 'ACCEPTED' and r.status = 'MATCHED'";      // link
	}

	public int countLink(String memberId, String tab) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int total = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from care_link l join care_request r on r.request_no = l.request_no"
			    + " where l.caregiver_id = ?" + whereLink(tab);
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) total = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return total;
	}

	public Vector<CareLinkBean> listLink(String memberId, String tab, int start, int cnt) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CareLinkBean> vlist = new Vector<CareLinkBean>();

		try {
			con = pool.getConnection();
			sql = "select l.link_no, l.request_no, l.started_by, l.status, l.offer_start, l.offer_end,"
			    + "       l.offer_pay, l.reg_date, r.target_type, r.gu, r.day_bit, r.start_time, r.end_time,"
			    + "       r.status as req_status, m.name,"
			    + "       (select count(*) from chat_message c"
			    + "         where c.link_no = l.link_no and c.sender_id != ? and c.read_yn = 'N') as unread"
			    + "  from care_link l"
			    + "  join care_request r on r.request_no = l.request_no"
			    + "  join member m on m.member_id = r.member_id"
			    + " where l.caregiver_id = ?" + whereLink(tab)
			    + " order by 8 desc, 1 desc limit ?, ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, memberId);
			pstmt.setInt(3, start);
			pstmt.setInt(4, cnt);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				CareLinkBean bean = new CareLinkBean();
				bean.setLinkNo(rs.getInt(1));
				bean.setRequestNo(rs.getInt(2));
				bean.setCaregiverId(memberId);
				bean.setStartedBy(rs.getString(3));
				bean.setStatus(rs.getString(4));
				bean.setOfferStart(rs.getString(5));
				bean.setOfferEnd(rs.getString(6));
				bean.setOfferPay(rs.getInt(7));
				bean.setRegDate(rs.getString(8));
				bean.setTargetType(rs.getString(9));
				bean.setGu(rs.getString(10));
				bean.setDayBit(rs.getString(11));
				bean.setStartTime(rs.getString(12));
				bean.setEndTime(rs.getString(13));
				bean.setRequestStatus(rs.getString(14));
				String name = rs.getString(15);
				if (!MatchMgr.isDisclosed(bean.getStatus(), bean.getRequestStatus())) {   // 수락·확정·완료일 때만 공개 (취소되면 다시 가림)
					name = MatchMgr.maskName(name);
				}
				bean.setCaregiverName(name);
				bean.setUnreadCount(rs.getInt(16));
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
	 * 추천을 다시 계산해야 하는 요청서 번호들. 프로필·활동 상태가 바뀔 때 부른다 (5장 "추천 다시 계산").
	 * 이 돌보미가 이미 추천 결과에 들어 있는 요청서(빠져야 할 수 있다)와,
	 * 모집 중이면서 이 돌보미의 활동 지역에 있는 요청서(새로 들어갈 수 있다)를 합친다.
	 * 모집 중이 아닌 요청서(만료·취소·확정)는 뺀다. makeRecommend 는 요청서 상태를 보지 않고 계산해서,
	 * 끝난 요청서의 옛 추천 줄까지 다시 계산하면 이미 지운 추천이 되살아난다.
	 */
	public Vector<Integer> listRecalcRequestNo(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<Integer> vlist = new Vector<Integer>();

		try {
			con = pool.getConnection();
			sql = "select rc.request_no from recommend rc join care_request q on q.request_no = rc.request_no"
			    + "  where rc.caregiver_id = ? and q.status = 'RECRUIT'"
			    + " union"
			    + " select r.request_no from care_request r where r.status = 'RECRUIT'"
			    + "    and r.gu in (select o.code_value from caregiver_option o where o.member_id = ? and o.kind = 'REGION')"
			    + " order by 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();
			while (rs.next()) vlist.addElement(Integer.valueOf(rs.getInt(1)));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 승인된 돌보미가 보유 자격을 새로 더하거나 바꿨을 때 승인 대기로 되돌린다 (CGV-03).
	 * 활동 여부(active_yn)는 그대로 둔다. 승인되면 관리자 화면이 updateApprove 로 다시 승인 상태로 바꾼다.
	 */
	public void requestReapproval(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		try {
			con = pool.getConnection();
			pstmt = con.prepareStatement("update caregiver set approve_status = 'PENDING', reject_reason = null"
			                           + " where member_id = ? and approve_status = 'APPROVED'");
			pstmt.setString(1, memberId);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 지금 이 돌보미에게 문의할 수 있는지 — 승인되고 활동 중이며, 회원 상태가 정상(탈퇴·정지 아님)이고 제한 등급이 아니어야 한다.
	 * 돌보미 찾기·추천·돌봄 요청(checkRequestSend)과 같은 기준이다.
	 */
	public boolean isInquirable(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		boolean ok = false;
		try {
			con = pool.getConnection();
			String sql = "select count(*) from caregiver c join member m on m.member_id = c.member_id"
			           + " where c.member_id = ? and c.approve_status = 'APPROVED' and c.active_yn = 'Y'"
			           + "   and m.status = 'ACTIVE' and m.match_grade != 'LIMITED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			ok = rs.next() && rs.getInt(1) > 0;
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return ok;
	}

	/**
	 * 이 돌보미가 들어 있던(또는 들어갈 수 있는) 요청서의 추천을 모두 다시 계산한다.
	 * 프로필·활동 상태·공고 말고도 등급·평점·완료 횟수·경험 태그가 바뀌면 점수가 달라지므로 그때마다 부른다.
	 * 이미 끝난 요청서에 남은 이 돌보미의 옛 추천 줄은 함께 지운다. 계산이 연결을 따로 열므로 열어 둔 연결 없이 부른다.
	 */
	public void recalcRecommend(String memberId) {
		if (memberId == null || "".equals(memberId)) return;

		Connection con = null;
		PreparedStatement pstmt = null;
		try {
			con = pool.getConnection();
			pstmt = con.prepareStatement("delete from recommend where caregiver_id = ? and request_no in"
			                           + " (select request_no from care_request where status <> 'RECRUIT')");
			pstmt.setString(1, memberId);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}

		RecommendMgr rec = new RecommendMgr();
		Vector<Integer> nos = listRecalcRequestNo(memberId);
		for (int i = 0; i < nos.size(); i++) rec.makeRecommend(nos.get(i).intValue());
	}

	/**
	 * 올린 파일 가운데 가장 최근 것의 저장 파일명. 없으면 null
	 * useKind : PROFILE / CERT. upload_file.member_id 로 찾는다.
	 */
	public String getSavedName(String memberId, String useKind) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String name = null;

		try {
			con = pool.getConnection();
			sql = "select saved_name from upload_file where use_kind = ? and member_id = ?"
			    + " order by file_no desc limit 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, useKind);
			pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) name = rs.getString(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return name;
	}
}
