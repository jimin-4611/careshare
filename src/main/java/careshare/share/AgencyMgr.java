package careshare.share;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.HashMap;
import java.util.Vector;

import careshare.common.DBConnectionMgr;
import careshare.common.UploadFileBean;

public class AgencyMgr {
	private DBConnectionMgr pool;
	
	public AgencyMgr() {
		
		
		try {
			pool = DBConnectionMgr.getInstance();
		} catch (Exception e) {
			e.printStackTrace();
		}
	}
	
	public AgencyBean getAgency(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		AgencyBean bean = null;
		try {
			con = pool.getConnection();
			sql = "select * from agency where agency_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			rs = pstmt.executeQuery();
			
			if(rs.next()) {
				bean = new AgencyBean();
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyType(rs.getString("agency_type"));
				bean.setAgencyCode(rs.getString("agency_code"));
				bean.setBizNo(rs.getString("biz_no"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setPhone(rs.getString("phone"));
				bean.setOpenTime(rs.getString("open_time"));
				bean.setIntro(rs.getString("intro"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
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
	 * 기관에 연결된 공개 사용 후기의 평균 만족도와 후기 수를 조회한다 (STA-01).
	 * 반환 값: avgSatisfaction = 평균 만족도, reviewCount = 후기 수
	 */
	public HashMap<String, Number> getReviewSummary(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		HashMap<String, Number> summary = new HashMap<String, Number>();
		summary.put("avgSatisfaction", 0.0);
		summary.put("reviewCount", 0);

		try {
			con = pool.getConnection();
			sql = "select round(avg(b.satisfaction), 1), count(*) "
					+ "from board b "
					+ "join rental r on b.rental_no = r.rental_no "
					+ "join product p on r.product_no = p.product_no "
					+ "where b.category = ? "
					+ "and b.status not in (?, ?) "
					+ "and p.agency_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "REVIEW");
			pstmt.setString(2, "HIDDEN");
			pstmt.setString(3, "DELETED");
			pstmt.setInt(4, agencyNo);
			rs = pstmt.executeQuery();

			if(rs.next()) {
				summary.put("avgSatisfaction", rs.getDouble(1));
				summary.put("reviewCount", rs.getInt(2));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return summary;
	}
	
	public void applyAgency(int agencyNo, String memberId, AgencyBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int updateCount = 0;
		try {
			con = pool.getConnection();
			sql = "update agency "
					+ "set member_id = ?, zipcode = ?, addr1 = ?, addr2 = ?, gu = ?, "
					+ "phone = ?, open_time = ?, intro = ?, approve_status = ? "
					+ "where agency_no = ? "
					+ "and agency_type in (?, ?) "
					+ "and member_id is null "
					+ "and approve_status = 'PENDING' "
					+ "and exists (select 1 from member "
					+ "where member_id = ? and member_type = ? and status = ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, bean.getZipcode());
			pstmt.setString(3, bean.getAddr1());
			pstmt.setString(4, bean.getAddr2());
			pstmt.setString(5, bean.getGu());
			pstmt.setString(6, bean.getPhone());
			pstmt.setString(7, bean.getOpenTime());
			pstmt.setString(8, bean.getIntro());
			pstmt.setString(9, "PENDING");
			pstmt.setInt(10, agencyNo);
			pstmt.setString(11, "PUBLIC");
			pstmt.setString(12, "BRANCH");
			pstmt.setString(13, memberId);
			pstmt.setString(14, "AGENCY");
			pstmt.setString(15, "ACTIVE");
			updateCount = pstmt.executeUpdate();

			if(updateCount == 0) {
				throw new IllegalStateException("이미 신청되었거나 선택할 수 없는 기관입니다.");
			}

		} catch (Exception e) {
			e.printStackTrace();
			throw new IllegalStateException("기관 신청을 처리하지 못했습니다.", e);
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/** 반려된 기관의 기존 정보를 수정하고 다시 승인 대기로 돌린다. */
	public void updateRejectedAgency(int agencyNo, String memberId, AgencyBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;
		int updateCount = 0;

		try {
			con = pool.getConnection();
			sql = "update agency "
					+ "set agency_type = ?, agency_name = ?, agency_code = ?, biz_no = ?, "
					+ "zipcode = ?, addr1 = ?, addr2 = ?, gu = ?, phone = ?, "
					+ "open_time = ?, intro = ?, approve_status = 'PENDING', reject_reason = null "
					+ "where agency_no = ? and member_id = ? and approve_status = 'REJECTED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getAgencyType());
			pstmt.setString(2, bean.getAgencyName());
			pstmt.setString(3, bean.getAgencyCode());
			pstmt.setString(4, bean.getBizNo());
			pstmt.setString(5, bean.getZipcode());
			pstmt.setString(6, bean.getAddr1());
			pstmt.setString(7, bean.getAddr2());
			pstmt.setString(8, bean.getGu());
			pstmt.setString(9, bean.getPhone());
			pstmt.setString(10, bean.getOpenTime());
			pstmt.setString(11, bean.getIntro());
			pstmt.setInt(12, agencyNo);
			pstmt.setString(13, memberId);
			updateCount = pstmt.executeUpdate();

			if(updateCount == 0) {
				throw new IllegalStateException("반려된 기관만 다시 신청할 수 있습니다.");
			}
		} catch (Exception e) {
			e.printStackTrace();
			throw new IllegalStateException("반려 기관 재신청 정보를 저장하지 못했습니다.", e);
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 화면에서 선택한 기관이 실제로 해당 유형이며 아직 다른 회원에게 배정되지 않았는지
	 * 서버에서 다시 확인한다. option 값은 브라우저에서 바꿀 수 있으므로 화면 필터만 믿지 않는다.
	 */
	public AgencyBean getAvailableAgency(int agencyNo, String agencyType) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		AgencyBean bean = null;
		if(!"PUBLIC".equals(agencyType) && !"BRANCH".equals(agencyType)) {
			return null;
		}
		try {
			con = pool.getConnection();
			sql = "select * from agency "
					+ "where agency_no = ? "
					+ "and agency_type = ? "
					+ "and member_id is null "
					+ "and approve_status = 'PENDING'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			pstmt.setString(2, agencyType);
			rs = pstmt.executeQuery();

			if(rs.next()) {
				bean = new AgencyBean();
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyType(rs.getString("agency_type"));
				bean.setAgencyCode(rs.getString("agency_code"));
				bean.setBizNo(rs.getString("biz_no"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setPhone(rs.getString("phone"));
				bean.setOpenTime(rs.getString("open_time"));
				bean.setIntro(rs.getString("intro"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
				bean.setRegDate(rs.getString("reg_date"));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/** 일반 렌탈 업체는 사전 등록 행을 연결하지 않고 승인 대기 기관을 새로 만든다. */
	public void insertRentalAgency(AgencyBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String normalizedBizNo = null;
		int insertCount = 0;
		try {
			normalizedBizNo = bean.getBizNo() == null
					? "" : bean.getBizNo().replaceAll("[^0-9]", "");
			if(!normalizedBizNo.matches("[0-9]{10}")) {
				throw new IllegalArgumentException("사업자등록번호는 숫자 10자리여야 합니다.");
			}

			con = pool.getConnection();
			sql = "insert into agency "
					+ "(member_id, agency_name, agency_type, biz_no, zipcode, addr1, addr2, "
					+ "gu, phone, open_time, intro, approve_status) "
					+ "select ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ? "
					+ "where not exists (select 1 from agency "
					+ "where agency_type = ? and regexp_replace(biz_no, '[^0-9]', '') = ?) "
					+ "and not exists (select 1 from agency where member_id = ?) "
					+ "and exists (select 1 from member "
					+ "where member_id = ? and member_type = ? and status = ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getMemberId());
			pstmt.setString(2, bean.getAgencyName());
			pstmt.setString(3, "RENTAL");
			pstmt.setString(4, normalizedBizNo);
			pstmt.setString(5, bean.getZipcode());
			pstmt.setString(6, bean.getAddr1());
			pstmt.setString(7, bean.getAddr2());
			pstmt.setString(8, bean.getGu());
			pstmt.setString(9, bean.getPhone());
			pstmt.setString(10, bean.getOpenTime());
			pstmt.setString(11, bean.getIntro());
			pstmt.setString(12, "PENDING");
			pstmt.setString(13, "RENTAL");
			pstmt.setString(14, normalizedBizNo);
			pstmt.setString(15, bean.getMemberId());
			pstmt.setString(16, bean.getMemberId());
			pstmt.setString(17, "AGENCY");
			pstmt.setString(18, "ACTIVE");
			insertCount = pstmt.executeUpdate();

			if(insertCount == 0) {
				throw new IllegalStateException("이미 신청된 회원이거나 사업자등록번호입니다.");
			}
		} catch (Exception e) {
			e.printStackTrace();
			throw new IllegalStateException("일반 렌탈 업체 신청을 저장하지 못했습니다.", e);
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/** RENTAL 기관 신청의 사업자등록증을 기관 번호와 회원 ID에 함께 연결한다. */
	public void insertRentalCertificateFile(UploadFileBean bean, String memberId, int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;
		int insertCount = 0;

		try {
			if(bean == null || memberId == null || "".equals(memberId)
					|| agencyNo <= 0 || bean.getSavedName() == null || "".equals(bean.getSavedName())) {
				throw new IllegalArgumentException("사업자등록증 정보를 확인할 수 없습니다.");
			}
			con = pool.getConnection();
			sql = "insert into upload_file "
					+ "(use_kind, target_no, member_id, origin_name, saved_name, file_size) "
					+ "values (?, ?, ?, ?, ?, ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "CERT");
			pstmt.setInt(2, agencyNo);
			pstmt.setString(3, memberId);
			pstmt.setString(4, bean.getOriginName());
			pstmt.setString(5, bean.getSavedName());
			pstmt.setInt(6, bean.getFileSize());
			insertCount = pstmt.executeUpdate();
			if(insertCount != 1) {
				throw new IllegalStateException("사업자등록증 정보를 저장하지 못했습니다.");
			}
		} catch(Exception e) {
			e.printStackTrace();
			throw new IllegalStateException("사업자등록증 정보를 저장하지 못했습니다.", e);
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 관리자 기관 승인 화면에서 RENTAL 기관이 제출한 가장 최근 사업자등록증을 조회한다. */
	public UploadFileBean getRentalCertificateFile(int agencyNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		UploadFileBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select * from upload_file "
					+ "where use_kind = ? and target_no = ? and member_id = ? "
					+ "order by file_no desc limit 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "CERT");
			pstmt.setInt(2, agencyNo);
			pstmt.setString(3, memberId);
			rs = pstmt.executeQuery();
			if(rs.next()) {
				bean = new UploadFileBean();
				bean.setFileNo(rs.getInt("file_no"));
				bean.setUseKind(rs.getString("use_kind"));
				bean.setTargetNo(rs.getInt("target_no"));
				bean.setOriginName(rs.getString("origin_name"));
				bean.setSavedName(rs.getString("saved_name"));
				bean.setFileSize(rs.getInt("file_size"));
				bean.setRegDate(rs.getString("reg_date"));
			}
		} catch(Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/** 회원당 기관은 하나이므로 신청 성공 여부와 중복 신청을 이 조회로 확인한다. */
	public AgencyBean getAgencyByMemberId(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		AgencyBean bean = null;
		try {
			con = pool.getConnection();
			sql = "select * from agency where member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();

			if(rs.next()) {
				bean = new AgencyBean();
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyType(rs.getString("agency_type"));
				bean.setAgencyCode(rs.getString("agency_code"));
				bean.setBizNo(rs.getString("biz_no"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setPhone(rs.getString("phone"));
				bean.setOpenTime(rs.getString("open_time"));
				bean.setIntro(rs.getString("intro"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
				bean.setRegDate(rs.getString("reg_date"));
			}
		} catch (Exception e) {
			e.printStackTrace();
			throw new IllegalStateException("회원의 기관 신청 정보를 조회하지 못했습니다.", e);
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}
	
	public AgencyBean verifyBranch(int agencyNo, String agencyCode, String agencyName, String addr1) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		AgencyBean bean = null;
		if(agencyCode == null || agencyName == null || addr1 == null) {
			return null;
		}
		try {
			con = pool.getConnection();
			sql = "select * from agency "
					+ "where agency_no = ? "
					+ "and agency_type = ? "
					+ "and agency_code = ? "
					+ "and agency_name = ? "
					+ "and addr1 = ? "
					+ "and member_id is null "
					+ "and approve_status = 'PENDING'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			pstmt.setString(2, "BRANCH");
			pstmt.setString(3, agencyCode.trim());
			pstmt.setString(4, agencyName.trim());
			pstmt.setString(5, addr1.trim());
			rs = pstmt.executeQuery();
			
			if(rs.next()) {
				bean = new AgencyBean();
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyType(rs.getString("agency_type"));
				bean.setAgencyCode(rs.getString("agency_code"));
				bean.setBizNo(rs.getString("biz_no"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setPhone(rs.getString("phone"));
				bean.setOpenTime(rs.getString("open_time"));
				bean.setIntro(rs.getString("intro"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
				bean.setRegDate(rs.getString("reg_date"));
			}
			
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}
	
	public AgencyBean verifyPublic(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		AgencyBean bean = null;
		try {
			con = pool.getConnection();
			sql = "select * from agency "
					+ "where agency_no = ? "
					+ "and agency_type = ? "
					+ "and member_id is null "
					+ "and approve_status = 'PENDING'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);
			pstmt.setString(2, "PUBLIC");
			rs = pstmt.executeQuery();
			
			if(rs.next()) {
				bean = new AgencyBean();
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyType(rs.getString("agency_type"));
				bean.setAgencyCode(rs.getString("agency_code"));
				bean.setBizNo(rs.getString("biz_no"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setPhone(rs.getString("phone"));
				bean.setOpenTime(rs.getString("open_time"));
				bean.setIntro(rs.getString("intro"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
				bean.setRegDate(rs.getString("reg_date"));
			}
			
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}
	
	public AgencyBean verifyRental(String bizNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		AgencyBean bean = null;
		String normalizedBizNo = null;
		normalizedBizNo = bizNo == null ? "" : bizNo.replaceAll("[^0-9]", "");
		if(!normalizedBizNo.matches("[0-9]{10}")) {
			return null;
		}
		try {
			con = pool.getConnection();
			sql = "select * from agency "
					+ "where regexp_replace(biz_no, '[^0-9]', '') = ? "
					+ "and agency_type = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, normalizedBizNo);
			pstmt.setString(2, "RENTAL");
			rs = pstmt.executeQuery();
			
			if(rs.next()) {
				bean = new AgencyBean();
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyType(rs.getString("agency_type"));
				bean.setAgencyCode(rs.getString("agency_code"));
				bean.setBizNo(rs.getString("biz_no"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setPhone(rs.getString("phone"));
				bean.setOpenTime(rs.getString("open_time"));
				bean.setIntro(rs.getString("intro"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
				bean.setRegDate(rs.getString("reg_date"));
			}
			
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}
	
	public Vector<AgencyBean> getPublicAgencyList() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<AgencyBean> vlist = new Vector<AgencyBean>();
		try {
			con = pool.getConnection();
			/* 승인 대기 중인 미연결 사전 등록 기관만 선택 목록에 표시한다. */
			sql = "select * from agency"
					+ " where agency_type = ?"
					+ " and member_id is null"
					+ " and approve_status = 'PENDING'"
					+ " order by 3";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "PUBLIC");
			rs = pstmt.executeQuery();
			
			while(rs.next()) {
				AgencyBean bean = new AgencyBean();
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyType(rs.getString("agency_type"));
				bean.setAgencyCode(rs.getString("agency_code"));
				bean.setBizNo(rs.getString("biz_no"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setPhone(rs.getString("phone"));
				bean.setOpenTime(rs.getString("open_time"));
				bean.setIntro(rs.getString("intro"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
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
	
	public Vector<AgencyBean> getBranchAgencyList() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<AgencyBean> vlist = new Vector<AgencyBean>();
		try {
			con = pool.getConnection();
			/* 승인 대기 중인 미연결 사전 등록 기관만 선택 목록에 표시한다. */
			sql = "select * from agency"
					+ " where agency_type = ?"
					+ " and member_id is null"
					+ " and approve_status = 'PENDING'"
					+ " order by 3";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "BRANCH");
			rs = pstmt.executeQuery();
			
			while(rs.next()) {
				AgencyBean bean = new AgencyBean();
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyType(rs.getString("agency_type"));
				bean.setAgencyCode(rs.getString("agency_code"));
				bean.setBizNo(rs.getString("biz_no"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setPhone(rs.getString("phone"));
				bean.setOpenTime(rs.getString("open_time"));
				bean.setIntro(rs.getString("intro"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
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
	
	public Vector<AgencyBean> getRentalAgencyList() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<AgencyBean> vlist = new Vector<AgencyBean>();
		try {
			con = pool.getConnection();
			sql = "select * from agency where agency_type = ? and member_id is null order by 3";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "RENTAL");
			rs = pstmt.executeQuery();
			
			while(rs.next()) {
				AgencyBean bean = new AgencyBean();
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyType(rs.getString("agency_type"));
				bean.setAgencyCode(rs.getString("agency_code"));
				bean.setBizNo(rs.getString("biz_no"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setPhone(rs.getString("phone"));
				bean.setOpenTime(rs.getString("open_time"));
				bean.setIntro(rs.getString("intro"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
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

	/**
	 * 공공 데이터 업로드에서 같은 기관 후보를 찾는다 (ADM-03).
	 * 공단 기관 코드, 사업자등록번호, 기관명·구 순서로 하나의 식별 조건만 사용한다.
	 * 현재 DB에는 이 값들의 UNIQUE 제약이 없으므로 결과를 모두 돌려준다.
	 */
	public Vector<AgencyBean> findAgencyForImport(AgencyBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<AgencyBean> vlist = new Vector<AgencyBean>();

		try {
			con = pool.getConnection();
			if(bean.getAgencyCode() != null && !"".equals(bean.getAgencyCode())) {
				sql = "select * from agency where agency_code = ? order by 1";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, bean.getAgencyCode());
			} else if(bean.getBizNo() != null && !"".equals(bean.getBizNo())) {
				sql = "select * from agency where biz_no = ? order by 1";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, bean.getBizNo());
			} else {
				sql = "select * from agency where agency_name = ? and gu = ? order by 1";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, bean.getAgencyName());
				pstmt.setString(2, bean.getGu());
			}
			rs = pstmt.executeQuery();

			while(rs.next()) {
				AgencyBean agency = new AgencyBean();
				agency.setAgencyNo(rs.getInt("agency_no"));
				agency.setMemberId(rs.getString("member_id"));
				agency.setAgencyName(rs.getString("agency_name"));
				agency.setAgencyType(rs.getString("agency_type"));
				agency.setAgencyCode(rs.getString("agency_code"));
				agency.setBizNo(rs.getString("biz_no"));
				agency.setZipcode(rs.getString("zipcode"));
				agency.setAddr1(rs.getString("addr1"));
				agency.setAddr2(rs.getString("addr2"));
				agency.setGu(rs.getString("gu"));
				agency.setPhone(rs.getString("phone"));
				agency.setOpenTime(rs.getString("open_time"));
				agency.setIntro(rs.getString("intro"));
				agency.setApproveStatus(rs.getString("approve_status"));
				agency.setRejectReason(rs.getString("reject_reason"));
				agency.setRegDate(rs.getString("reg_date"));
				vlist.addElement(agency);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 공공 데이터에만 있는 신규 기관을 가입 전 상태로 등록한다 (ADM-03). */
	public void insertAgencyData(AgencyBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into agency"
					+ " (agency_name, agency_type, agency_code, biz_no, zipcode, addr1, addr2, gu, phone)"
					+ " values (?, ?, ?, ?, ?, ?, ?, ?, ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getAgencyName());
			pstmt.setString(2, bean.getAgencyType());
			pstmt.setString(3, bean.getAgencyCode());
			pstmt.setString(4, bean.getBizNo());
			pstmt.setString(5, bean.getZipcode());
			pstmt.setString(6, bean.getAddr1());
			pstmt.setString(7, bean.getAddr2());
			pstmt.setString(8, bean.getGu());
			pstmt.setString(9, bean.getPhone());
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 가입 전 기관의 공공 데이터를 CSV 값으로 갱신한다 (ADM-03). */
	public void updateUnjoinedAgencyData(int agencyNo, AgencyBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update agency"
					+ " set agency_name = ?, agency_type = ?, agency_code = ?, biz_no = ?,"
					+ " zipcode = ?, addr1 = ?, addr2 = ?, gu = ?, phone = ?"
					+ " where agency_no = ? and member_id is null";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getAgencyName());
			pstmt.setString(2, bean.getAgencyType());
			pstmt.setString(3, bean.getAgencyCode());
			pstmt.setString(4, bean.getBizNo());
			pstmt.setString(5, bean.getZipcode());
			pstmt.setString(6, bean.getAddr1());
			pstmt.setString(7, bean.getAddr2());
			pstmt.setString(8, bean.getGu());
			pstmt.setString(9, bean.getPhone());
			pstmt.setInt(10, agencyNo);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 가입된 기관의 비어 있는 선택 컬럼만 공공 데이터로 보충한다 (ADM-03). */
	public void fillJoinedAgencyBlank(int agencyNo, AgencyBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update agency"
					+ " set agency_code = case when agency_code is null or agency_code = '' then ? else agency_code end,"
					+ " biz_no = case when biz_no is null or biz_no = '' then ? else biz_no end,"
					+ " zipcode = case when zipcode is null or zipcode = '' then ? else zipcode end,"
					+ " addr1 = case when addr1 is null or addr1 = '' then ? else addr1 end,"
					+ " addr2 = case when addr2 is null or addr2 = '' then ? else addr2 end,"
					+ " phone = case when phone is null or phone = '' then ? else phone end"
					+ " where agency_no = ? and member_id is not null";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getAgencyCode());
			pstmt.setString(2, bean.getBizNo());
			pstmt.setString(3, bean.getZipcode());
			pstmt.setString(4, bean.getAddr1());
			pstmt.setString(5, bean.getAddr2());
			pstmt.setString(6, bean.getPhone());
			pstmt.setInt(7, agencyNo);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 업로드 시작 시점의 기존 기관 번호 목록을 읽는다 (ADM-03). */
	public Vector<Integer> listAgencyNoForImport() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<Integer> vlist = new Vector<Integer>();

		try {
			con = pool.getConnection();
			sql = "select agency_no from agency order by 1";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while(rs.next()) {
				vlist.addElement(Integer.valueOf(rs.getInt("agency_no")));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** ADM-03 CSV의 소재지가 부산 16개 구·군인지 확인한다. */
	public boolean isBusanGu(String gu) {
		String[] busanAreas = {"강서구","금정구","기장군","남구","동구","동래구","부산진구",
				"북구","사상구","사하구","서구","수영구","연제구","영도구","중구","해운대구"};

		if(gu == null || "".equals(gu)) {
			return false;
		}
		for(int i = 0; i < busanAreas.length; i++) {
			if(busanAreas[i].equals(gu)) {
				return true;
			}
		}
		return false;
	}
	
	
}
























