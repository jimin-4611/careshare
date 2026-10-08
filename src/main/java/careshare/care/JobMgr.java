package careshare.care;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

import careshare.common.DBConnectionMgr;

/**
 * 구직 공고 관리 — 케어 ② 담당
 *
 * 대상 테이블: job_post
 * 기능 코드: CGV-06, CGV-07
 *
 * 작성 규칙은 careshare.common.MemberMgr 와 같다. 고치기·마감에는 번호와 함께
 * 작성자(member_id)도 조건에 넣어, 주소창의 번호만 바꿔 남의 공고를 고치지 못하게 한다.
 * 상태는 OPEN(모집 중) / CLOSED(마감) / EXPIRED(기간 지남) 세 가지뿐이다.
 */
public class JobMgr {

	private DBConnectionMgr pool;

	public JobMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/** 공고 한 건. 없으면 null */
	public JobPostBean getPost(int postNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		JobPostBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select post_no, member_id, start_date, end_date, day_bit, start_time, end_time,"
			    + "       care_type, care_type_etc, pay, pay_nego, intro, status, reg_date"
			    + "  from job_post where post_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, postNo);
			rs = pstmt.executeQuery();
			if (rs.next()) bean = bind(rs);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/** 내 공고 전부, 최근 것부터. 기간이 지난 것은 먼저 EXPIRED 로 바꿔 둔다 */
	public Vector<JobPostBean> listByCaregiver(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<JobPostBean> vlist = new Vector<JobPostBean>();

		expireOld();
		try {
			con = pool.getConnection();
			sql = "select post_no, member_id, start_date, end_date, day_bit, start_time, end_time,"
			    + "       care_type, care_type_etc, pay, pay_nego, intro, status, reg_date"
			    + "  from job_post where member_id = ? order by 1 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			while (rs.next()) vlist.addElement(bind(rs));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 지금 모집 중인 내 공고 수. 한 사람이 동시에 올릴 수 있는 공고는 1개다 (CGV-06) */
	public int countOpen(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		expireOld();
		try {
			con = pool.getConnection();
			sql = "select count(*) from job_post where member_id = ? and status = 'OPEN'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/**
	 * 공고 등록. 상태는 OPEN 으로 들어간다.
	 * 돌보미 한 명이 동시에 올릴 수 있는 공고는 1개인데, "모집 중인 공고가 있는지 보고 → 넣는" 두 걸음 사이에
	 * 같은 요청이 한 번 더 들어오면(올리기를 빠르게 두 번 누르면) 둘 다 통과해 2건이 생긴다.
	 * 그래서 돌보미 행을 잠가서(for update) 같은 돌보미의 등록을 한 줄로 세우고, 잠근 채로 확인하고 넣는다.
	 * 반환 : 1 올렸다 / 0 이미 모집 중인 공고가 있다 / -1 저장하지 못했다
	 */
	public int insertPost(JobPostBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int result = -1;

		expireOld();                      // 기간이 지난 옛 공고가 "모집 중" 으로 남아 막지 않게 먼저 정리한다
		try {
			con = pool.getConnection();
			con.setAutoCommit(false);

			sql = "select member_id from caregiver where member_id = ? for update";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getMemberId());
			rs = pstmt.executeQuery();
			if (!rs.next()) { con.rollback(); return -1; }
			rs.close();
			pstmt.close();

			sql = "select count(*) from job_post where member_id = ? and status = 'OPEN'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getMemberId());
			rs = pstmt.executeQuery();
			if (rs.next() && rs.getInt(1) > 0) { con.rollback(); return 0; }
			rs.close();
			pstmt.close();

			sql = "insert into job_post (member_id, start_date, end_date, day_bit, start_time, end_time,"
			    + "                      care_type, care_type_etc, pay, pay_nego, intro, status, reg_date)"
			    + " values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'OPEN', now())";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1,  bean.getMemberId());
			pstmt.setString(2,  bean.getStartDate());
			pstmt.setString(3,  bean.getEndDate());
			pstmt.setString(4,  bean.getDayBit());
			pstmt.setString(5,  bean.getStartTime());
			pstmt.setString(6,  bean.getEndTime());
			pstmt.setString(7,  bean.getCareType());
			pstmt.setString(8,  bean.getCareTypeEtc());
			pstmt.setInt(9,     bean.getPay());
			pstmt.setString(10, bean.getPayNego());
			pstmt.setString(11, bean.getIntro());
			pstmt.executeUpdate();
			con.commit();
			result = 1;
		} catch (Exception e2) {
			if (con != null) { try { con.rollback(); } catch (Exception ex) {} }
			e2.printStackTrace();
		} finally {
			if (con != null) { try { con.setAutoCommit(true); } catch (Exception ex) {} }
			pool.freeConnection(con, pstmt, rs);
		}
		return result;
	}

	/** 공고 고치기. 모집 중인 내 공고만 고쳐진다 */
	public void updatePost(JobPostBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update job_post"
			    + "   set start_date = ?, end_date = ?, day_bit = ?, start_time = ?, end_time = ?,"
			    + "       care_type = ?, care_type_etc = ?, pay = ?, pay_nego = ?, intro = ?"
			    + " where post_no = ? and member_id = ? and status = 'OPEN'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1,  bean.getStartDate());
			pstmt.setString(2,  bean.getEndDate());
			pstmt.setString(3,  bean.getDayBit());
			pstmt.setString(4,  bean.getStartTime());
			pstmt.setString(5,  bean.getEndTime());
			pstmt.setString(6,  bean.getCareType());
			pstmt.setString(7,  bean.getCareTypeEtc());
			pstmt.setInt(8,     bean.getPay());
			pstmt.setString(9,  bean.getPayNego());
			pstmt.setString(10, bean.getIntro());
			pstmt.setInt(11,    bean.getPostNo());
			pstmt.setString(12, bean.getMemberId());
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 공고 마감 (CGV-07). 모집 중인 내 공고만 CLOSED 로 바뀐다 */
	public void closePost(int postNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update job_post set status = 'CLOSED'"
			    + " where post_no = ? and member_id = ? and status = 'OPEN'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, postNo);
			pstmt.setString(2, memberId);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 가능 종료일이 지난 모집 중 공고를 EXPIRED 로 바꾼다.
	 * 공고가 사라지면 추천 점수의 일정 기준이 프로필로 돌아가므로, 만료된 공고의 돌보미는 추천을 다시 계산한다.
	 * 만료된 공고가 없으면 아무것도 쓰지 않는다 (이 메서드는 공고를 읽을 때마다 불린다).
	 */
	public void expireOld() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<String> owners = new Vector<String>();       // 이번에 만료되는 공고의 돌보미

		try {
			con = pool.getConnection();
			sql = "select distinct member_id from job_post where status = 'OPEN' and end_date < curdate()";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) owners.addElement(rs.getString(1));
			rs.close();
			pstmt.close();

			if (owners.size() > 0) {
				sql = "update job_post set status = 'EXPIRED' where status = 'OPEN' and end_date < curdate()";
				pstmt = con.prepareStatement(sql);
				pstmt.executeUpdate();
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		recalcRecommend(owners);                             // 연결을 돌려준 뒤에 계산한다 (계산이 연결을 따로 연다)
	}

	/**
	 * 공고를 올리거나 고치거나 마감한 돌보미의 추천을 다시 계산한다.
	 * RecommendMgr 는 구직 공고가 있으면 공고의 요일·시각으로 일정 점수를 매기므로,
	 * 공고가 바뀌면 이 돌보미가 들어 있던 요청서와 활동 지역의 모집 중 요청서의 추천을 다시 만들어야 한다.
	 * 돌보미 프로필 수정(caregiverProc.jsp)·활동 상태 변경(statusProc.jsp)과 같은 방식이다.
	 */
	public void recalcRecommend(String memberId) {
		Vector<String> one = new Vector<String>();
		one.addElement(memberId);
		recalcRecommend(one);
	}

	/** 돌보미 여럿의 추천을 다시 계산한다. 같은 요청서는 한 번만 계산한다 */
	public void recalcRecommend(Vector<String> memberIds) {
		if (memberIds == null || memberIds.size() == 0) return;
		CaregiverMgr cMgr = new CaregiverMgr();
		RecommendMgr rec = new RecommendMgr();
		java.util.HashSet<Integer> done = new java.util.HashSet<Integer>();
		for (int i = 0; i < memberIds.size(); i++) {
			Vector<Integer> nos = cMgr.listRecalcRequestNo(memberIds.get(i));
			for (int k = 0; k < nos.size(); k++) {
				if (done.add(nos.get(k))) rec.makeRecommend(nos.get(k).intValue());
			}
		}
	}

	private JobPostBean bind(ResultSet rs) throws Exception {
		JobPostBean b = new JobPostBean();
		b.setPostNo(rs.getInt("post_no"));
		b.setMemberId(rs.getString("member_id"));
		b.setStartDate(rs.getString("start_date"));
		b.setEndDate(rs.getString("end_date"));
		b.setDayBit(rs.getString("day_bit"));
		b.setStartTime(rs.getString("start_time"));
		b.setEndTime(rs.getString("end_time"));
		b.setCareType(rs.getString("care_type"));
		b.setCareTypeEtc(rs.getString("care_type_etc"));
		b.setPay(rs.getInt("pay"));
		b.setPayNego(rs.getString("pay_nego"));
		b.setIntro(rs.getString("intro"));
		b.setStatus(rs.getString("status"));
		b.setRegDate(rs.getString("reg_date"));
		return b;
	}
}
