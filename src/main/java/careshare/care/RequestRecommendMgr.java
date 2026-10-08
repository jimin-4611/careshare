package careshare.care;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Date;
import java.sql.Time;
import java.util.Vector;

import careshare.common.DBConnectionMgr;

/**
 * 돌보미에게 맞는 열린 요청서 추천 (CGV-04) — 케어 ② 담당
 *
 * 요청서 → 돌보미 추천(RecommendMgr)의 반대 방향이다. 그쪽은 요청서 한 건에 맞는 돌보미를 골라
 * recommend 표에 저장하고, 이쪽은 돌보미 한 명에게 맞는 요청서를 그때그때 계산해서 돌려준다.
 * (listForProfile 처럼 저장하지 않는다. 새 요청서가 올라올 때마다 모든 돌보미의 결과를 고쳐 둘 필요가 없다)
 *
 * 기준은 같은 점수다. 일정 28 · 업무 24 · 상황 경험 14 · 평점 14 · 신뢰와 응답 15 · 선호 성별 5
 *   - 일정은 모집 중인 내 구직 공고의 기간이 그 요청서의 기간과 겹치면 공고의 요일·시각을, 아니면 프로필의 값을 쓴다.
 *     하루 돌봄은 시작일의 요일로 보고, 필요한 도움의 "기타" 는 업무 점수에서 뺀다 (RecommendMgr 와 같은 규칙).
 *   - 후보 : 모집 중 · 제안 받기가 켜짐 · 내 활동 지역 · 내가 돌볼 수 있는 대상 · 내가 쓴 것이 아님
 *   - 요일과 시각이 절반도 안 겹치면 후보에서 뺀다 (RecommendMgr 와 같은 기준).
 *
 * 돌려주는 RecommendBean 에는 요청서 번호(requestNo) · 점수(score) · 추천 이유(reason) 만 채운다.
 * 요청서 내용은 RequestMgr.getRequest 로 읽는다.
 * 작성 규칙은 careshare.common.MemberMgr 와 같다.
 */
public class RequestRecommendMgr {

	private static final double MIN_TIME_RATE = 0.5;
	private static final double MIN_DAY_RATE  = 0.5;

	private DBConnectionMgr pool;

	public RequestRecommendMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/** 돌보미에게 맞는 열린 요청서를 점수 순으로 limit 개. 승인된 돌보미가 아니면 빈 목록이다 */
	public Vector<RecommendBean> listForCaregiver(String memberId, int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<RecommendBean> list = new Vector<RecommendBean>();

		try {
			con = pool.getConnection();

			/* 1. 내 조건 — 프로필 */
			sql = "select c.day_bit, c.start_time, c.end_time, c.avg_rating, c.review_count, c.response_rate,"
			    + "       c.gender, m.match_grade"
			    + "  from caregiver c join member m on m.member_id = c.member_id"
			    + " where c.member_id = ? and c.approve_status = 'APPROVED' and c.active_yn = 'Y'"
			    + "   and m.status = 'ACTIVE' and m.match_grade != 'LIMITED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (!rs.next()) return list;

			String cDay    = rs.getString("day_bit");
			Time   cStart  = rs.getTime("start_time");
			Time   cEnd    = rs.getTime("end_time");
			double rating  = (rs.getInt("review_count") > 0) ? rs.getDouble("avg_rating") : 3.0;
			double rate    = rating / 5.0;
			double trust   = (gradeScore(rs.getString("match_grade")) + rs.getInt("response_rate") / 100.0) / 2.0;
			String cGender = rs.getString("gender");
			rs.close();
			pstmt.close();

			/* 모집 중인 구직 공고가 있으면, 공고 기간이 요청 기간과 하루라도 겹치는 요청서에 한해 그 공고의 요일·시각이 기준이다.
			   기간이 안 겹치는 요청서는 프로필의 요일·시각으로 본다. 보호자 쪽 추천(RecommendMgr)이 같은 규칙이라, 그래야
			   같은 돌보미와 요청서 한 쌍의 점수가 두 방향에서 어긋나지 않는다. 공고는 하나만 게시할 수 있다(CGV-06) */
			String pDay = null;  Time pStart = null, pEnd = null;  Date pFrom = null, pTo = null;
			sql = "select day_bit, start_time, end_time, start_date, end_date from job_post"
			    + " where member_id = ? and status = 'OPEN'"
			    + " order by post_no desc limit 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				pDay   = rs.getString("day_bit");
				pStart = rs.getTime("start_time");
				pEnd   = rs.getTime("end_time");
				pFrom  = rs.getDate("start_date");
				pTo    = rs.getDate("end_date");
			}
			rs.close();
			pstmt.close();

			Vector<String> cTask = getCgvOption(con, memberId, "TASK");
			Vector<String> cExp  = getCgvOption(con, memberId, "EXP");

			/* 2. 후보 요청서 */
			sql = "select r.request_no, r.day_bit, r.start_time, r.end_time, r.pref_gender,"
			    + "       r.care_type, r.start_date, r.end_date"
			    + "  from care_request r"
			    + " where r.status = 'RECRUIT' and r.offer_yn = 'Y' and r.member_id != ?"
			    + "   and r.gu in (select o.code_value from caregiver_option o where o.member_id = ? and o.kind = 'REGION')"
			    + "   and r.target_type in (select o.code_value from caregiver_option o where o.member_id = ? and o.kind = 'TARGET')";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, memberId);
			pstmt.setString(3, memberId);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				int reqNo = rs.getInt("request_no");

				/* 요청 기간 — 하루 돌봄은 시작일 하루, 끝을 안 정한 정기는 끝이 없는 것으로 본다 (RecommendMgr 와 같다) */
				String rType = rs.getString("care_type");
				Date rSDate = rs.getDate("start_date");
				Date rEDate = rs.getDate("end_date");
				if (rSDate == null) rSDate = new Date(System.currentTimeMillis());
				Date rLast = "ONEDAY".equals(rType) ? rSDate : (rEDate != null ? rEDate : Date.valueOf("9999-12-31"));

				/* 하루 돌봄은 그날 하루뿐이다. 요일은 시작일의 요일로 본다 — 요일을 안 골라 0000000 이면 요일 비율이 1.0 이 되어
				   그날 일할 수 없는 돌보미도 일정 기준을 통과하기 때문이다 */
				String rDay = rs.getString("day_bit");
				if ("ONEDAY".equals(rType)) rDay = dayBitOf(rSDate);

				/* 일정 기준 — 공고 기간이 요청 기간과 겹치면 공고, 아니면 프로필 */
				boolean byPost = pFrom != null && pTo != null && !pFrom.after(rLast) && !pTo.before(rSDate);
				String useDay   = byPost ? pDay   : cDay;
				Time   useStart = byPost ? pStart : cStart;
				Time   useEnd   = byPost ? pEnd   : cEnd;

				double dayRate  = dayOverlap(rDay, useDay);
				double timeRate = timeOverlap(rs.getTime("start_time"), rs.getTime("end_time"), useStart, useEnd);
				if (dayRate < MIN_DAY_RATE || timeRate < MIN_TIME_RATE) continue;
				double sched = dayRate * timeRate;

				Vector<String> rHelp = getReqOption(con, reqNo, "HELP");
				/* 필요한 도움의 "기타" 는 보호자가 직접 적은 말이라 돌보미의 업무 목록과 맞춰 볼 수 없다.
				   그대로 두면 분모만 늘어 기타를 고른 요청서의 업무 점수가 깎인다 (RecommendMgr 도 같게 뺀다) */
				rHelp.removeAll(java.util.Collections.singleton("기타"));
				Vector<String> rTag  = getReqOption(con, reqNo, "SITUATION");
				double task = ratio(rHelp, cTask);
				double expr = ratio(rTag, cExp);

				String prefG = rs.getString("pref_gender");
				double gender = (prefG == null || prefG.trim().equals("") || prefG.equals(cGender)) ? 1.0 : 0.0;

				int score = (int) Math.round(sched * 28 + task * 24 + expr * 14 + rate * 14 + trust * 15 + gender * 5);

				RecommendBean bean = new RecommendBean();
				bean.setDirection("TO_REQUEST");
				bean.setRequestNo(reqNo);
				bean.setCaregiverId(memberId);
				bean.setScore(score);
				bean.setReason(makeReason(sched, task, rTag, cExp));
				list.add(bean);
			}

			list.sort((a, b) -> b.getScore() - a.getScore());
			while (list.size() > limit) list.remove(list.size() - 1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return list;
	}

	/* ── 아래는 RecommendMgr 와 같은 계산이다. 그쪽이 private 이라 같은 식을 둔다 ── */

	/** 날짜의 요일 하나만 켠 요일 비트. 예 : 2026-10-26(월) → 1000000 */
	private String dayBitOf(Date d) {
		int idx = d.toLocalDate().getDayOfWeek().getValue() - 1;     // 월=0 … 일=6
		StringBuffer sb = new StringBuffer("0000000");
		sb.setCharAt(idx, '1');
		return sb.toString();
	}

	private double dayOverlap(String rDay, String cDay) {
		if (rDay == null || cDay == null || rDay.length() < 7 || cDay.length() < 7) return 0;
		int need = 0, both = 0;
		for (int i = 0; i < 7; i++) {
			if (rDay.charAt(i) == '1') {
				need++;
				if (cDay.charAt(i) == '1') both++;
			}
		}
		return (need == 0) ? 1.0 : (double) both / need;
	}

	/** 종료가 시작보다 이르면 자정을 넘은 것(야간)이다. 돌보미 구간을 하루 앞뒤로 밀어 세 번 비교한다 */
	private double timeOverlap(Time rs, Time re, Time cs, Time ce) {
		if (rs == null || re == null || cs == null || ce == null) return 0;
		int r1 = toMin(rs), r2 = toMin(re);
		int c1 = toMin(cs), c2 = toMin(ce);
		if (r2 <= r1) r2 += 1440;
		if (c2 <= c1) c2 += 1440;
		int both = overlap(r1, r2, c1, c2) + overlap(r1, r2, c1 + 1440, c2 + 1440) + overlap(r1, r2, c1 - 1440, c2 - 1440);
		int need = r2 - r1;
		return (need <= 0) ? 0 : Math.min(1.0, (double) both / need);
	}

	private int overlap(int a1, int a2, int b1, int b2) {
		int v = Math.min(a2, b2) - Math.max(a1, b1);
		return (v > 0) ? v : 0;
	}

	private int toMin(Time t) {
		String s = t.toString();
		return Integer.parseInt(s.substring(0, 2)) * 60 + Integer.parseInt(s.substring(3, 5));
	}

	private double ratio(Vector<String> need, Vector<String> have) {
		if (need == null || need.size() == 0) return 1.0;
		int cnt = 0;
		for (int i = 0; i < need.size(); i++) if (have.contains(need.get(i))) cnt++;
		return (double) cnt / need.size();
	}

	private double gradeScore(String grade) {
		if ("EXCELLENT".equals(grade)) return 1.0;
		if ("NORMAL".equals(grade))    return 0.7;
		if ("CAUTION".equals(grade))   return 0.3;
		return 0.0;
	}

	/** 추천 이유 — 점수 기여가 큰 항목만 적는다. 상황 태그는 코드라 화면에서 이름으로 바꿔 쓸 수 있게 코드째 둔다 */
	private String makeReason(double sched, double task, Vector<String> rTag, Vector<String> cExp) {
		StringBuffer sb = new StringBuffer();
		if (sched >= 0.99) sb.append("내 일정과 모두 일치");
		else if (sched >= 0.6) sb.append("내 일정과 대부분 맞음");
		if (task >= 0.99) {
			if (sb.length() > 0) sb.append(" · ");
			sb.append("필요한 도움 모두 가능");
		}
		for (int i = 0; i < rTag.size(); i++) {
			if (cExp.contains(rTag.get(i))) {
				if (sb.length() > 0) sb.append(" · ");
				sb.append("같은 상황 돌봄 경험 있음");
				break;
			}
		}
		return sb.length() == 0 ? "활동 지역과 돌볼 대상이 맞음" : sb.toString();
	}

	private Vector<String> getCgvOption(Connection con, String memberId, String kind) throws Exception {
		Vector<String> v = new Vector<String>();
		PreparedStatement p = null;
		ResultSet r = null;
		try {
			p = con.prepareStatement("select code_value, tag_code from caregiver_option where member_id = ? and kind = ?");
			p.setString(1, memberId);
			p.setString(2, kind);
			r = p.executeQuery();
			while (r.next()) {
				String val = "EXP".equals(kind) ? r.getString("tag_code") : r.getString("code_value");
				if (val != null) v.add(val);
			}
		} finally {
			if (r != null) r.close();
			if (p != null) p.close();
		}
		return v;
	}

	private Vector<String> getReqOption(Connection con, int requestNo, String kind) throws Exception {
		Vector<String> v = new Vector<String>();
		PreparedStatement p = null;
		ResultSet r = null;
		try {
			p = con.prepareStatement("select code_value, tag_code from request_option where request_no = ? and kind = ?");
			p.setInt(1, requestNo);
			p.setString(2, kind);
			r = p.executeQuery();
			while (r.next()) {
				String val = "SITUATION".equals(kind) ? r.getString("tag_code") : r.getString("code_value");
				if (val != null) v.add(val);
			}
		} finally {
			if (r != null) r.close();
			if (p != null) p.close();
		}
		return v;
	}
}
