#!/usr/bin/env bash
# 개인정보처리방침 정합 검사.
#
# 🔴 **표시와 링크가 갈리는 것**이 이 파일에서 가장 나기 쉬운 실수다.
#    `<a href="mailto:A">B</a>` 처럼 한쪽만 고치면 눈으로는 안 보인다.
set -uo pipefail
F=index.html
pass=0; fail=0
ok(){ printf '  ✅ %s\n' "$1"; pass=$((pass+1)); }
no(){ printf '  ❌ %s\n' "$1"; fail=$((fail+1)); }

echo "═══ 개인정보처리방침 정합 ═══"

# T1 옛 주소가 남지 않았다
[[ $(grep -c 'sh11ddong' $F) -eq 0 ]] && ok 'T1 옛 이메일이 남아 있지 않다' || no 'T1 옛 이메일이 남아 있다'

# T2 새 주소가 한글·영문 양쪽에 있다
[[ $(grep -c 'professian-support@naver.com' $F) -ge 2 ]] \
  && ok 'T2 새 이메일이 한글·영문 요약 양쪽에 있다' \
  || no 'T2 새 이메일이 한쪽에만 있다 — 영문 요약을 빠뜨리기 쉽다'

# T3 🔴 mailto 링크와 표시 문자열이 같다
bad=$(grep -o 'mailto:[^"]*">[^<]*<' $F | awk -F'">' '{gsub("mailto:","",$1); gsub("<","",$2); if ($1 != $2) print}')
[[ -z "$bad" ]] && ok 'T3 mailto 링크와 표시 주소가 같다' || no "T3 🔴 링크와 표시가 갈렸다: $bad"

# T4 상호가 있다
grep -q '해드리오' $F && ok 'T4 상호(처리자)가 적혀 있다' || no 'T4 상호가 없다 — 처리 주체를 알 수 없다'

# T5 보호책임자가 있다 (성명 또는 부서명)
grep -q '개인정보 보호책임자' $F && ok 'T5 개인정보 보호책임자 항목이 있다' || no 'T5 보호책임자가 없다'

# T6 Firebase 처리위탁이 명시돼 있다
grep -q 'Firebase Crashlytics' $F && grep -q 'Google LLC' $F \
  && ok 'T6 Firebase 처리위탁이 명시돼 있다' \
  || no 'T6 🔴 Firebase 를 쓰는데 위탁을 안 적었다 — 스토어 신고와 갈린다'

# T7 「(무엇도 한정하지 않고) 개인정보를 수집하지 않는다」는 단정이 없다
#
# ⚠️ 처음엔 한 문장(`어떠한 개인정보도…`)만 찾았다. **§1 개요에 다른 표현으로
#    같은 단정이 또 있었고**, 변조 S6 이 그것을 되살렸는데 미검출이었다.
#    문장이 아니라 **종류**를 잡는다.
bad7=$(grep -n '개인정보를 수집하지 않습니다' $F | grep -v '금융정보' || true)
[[ -z "$bad7" ]] && ok 'T7 사실과 다른 단정이 없다' || no "T7 🔴 단정이 남아 있다: $bad7"

# T8 최종 수정일이 갱신됐다
grep -q '최종 수정일: 2026년 12월 9일' $F && ok 'T8 최종 수정일이 갱신됐다' || no 'T8 최종 수정일이 낡았다'

# T8b 영문 요약의 최종 수정일이 한글 본문과 같다 (2026-12-05 — 한글만 고치고 영문을 빠뜨렸다)
grep -q 'Last updated: December 9, 2026' $F && ok 'T8b 영문 최종 수정일이 한글과 같다' || no 'T8b 영문 최종 수정일이 한글과 다르다'

echo
# T-EN 🔴 영문 요약이 한글 본문과 모순되지 않는다 (2026-11-29)
#   한글 본문은 Firebase Analytics·Crashlytics 와 Google 위탁을 밝히는데 영문 요약이
#   「분석 없음 · 크래시 보고 없음 · 제3자 공유 없음」이라고 적고 있었다. 9월 5일에
#   한글만 고치고 영문을 빠뜨렸다.
if grep -q 'Firebase' $F; then
  en=$(sed -n '/English Summary/,$p' $F)
  echo "$en" | grep -qiE 'no analytics|no crash reporting|transferred internationally' \
    && no 'T-EN 🔴 영문 요약이 「분석 없음/크래시 보고 없음/국외 이전 없음」이라고 적었는데 한글 본문은 Firebase 를 밝힌다' \
    || ok 'T-EN 영문 요약이 Firebase 수집을 부정하지 않는다'
  echo "$en" | grep -q 'Firebase' \
    && ok 'T-EN 영문 요약이 Firebase 를 밝힌다' \
    || no 'T-EN 영문 요약에 Firebase 언급이 없다'
fi

# T9 클립보드 읽기(문자 붙여넣기) 고지가 한글·영문 양쪽에 있다
[[ $(grep -c '문자 붙여넣기' $F) -ge 2 ]] && grep -q 'paste message' $F \
  && ok 'T9 클립보드 읽기 고지가 한글·영문에 있다' \
  || no 'T9 🔴 클립보드 읽기 고지가 빠졌다 — 앱 동작과 방침이 갈린다'

# T10 위젯·말로 입력 고지가 한글·영문 양쪽에 있고, 마이크 권한을 요청하지 않는다는 말이 있다
[[ $(grep -c '홈 화면 위젯' $F) -ge 2 ]] && grep -q 'home-screen widget' $F \
  && [[ $(grep -c '말로 입력' $F) -ge 2 ]] && grep -q 'voice input' $F \
  && grep -q '마이크(녹음) 권한을 요청하지 않습니다' $F && grep -q 'does <strong>not</strong> request the microphone permission' $F \
  && ok 'T10 위젯·말로 입력 고지가 한글·영문에 있다' \
  || no 'T10 🔴 위젯·말로 입력 고지가 빠졌다 — 앱 동작과 방침이 갈린다'

# T11 반복 지출·결산 카드 고지가 한글·영문 양쪽에 있고, 금액·이름을 알림에 싣지 않으며 추가 권한이 없다는 말이 있다
[[ $(grep -c '결산 카드' $F) -ge 3 ]] && grep -q 'share card' $F \
  && grep -q '반복 지출' $F && grep -q 'recurring spending' $F \
  && grep -q '알림에는 <strong>금액과 항목 이름을 싣지 않습니다.</strong>' $F && grep -q 'shows no amount or name' $F \
  && grep -q '저장소·사진 접근 권한 없음' $F \
  && ok 'T11 반복 지출·결산 카드 고지가 한글·영문에 있다' \
  || no 'T11 🔴 반복 지출·결산 카드 고지가 빠졌다 — 앱 동작과 방침이 갈린다'

echo "═══ $pass/$((pass+fail)) ═══"
[[ $fail -eq 0 ]]
