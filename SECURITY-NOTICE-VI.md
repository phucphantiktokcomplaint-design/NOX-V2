# Bảo mật

Credential GitHub Personal Access Token từng bị nhúng trong `LicenseManager.swift` đã được thay bằng placeholder. Hãy **revoke token cũ ngay** trong GitHub Settings → Developer settings → Personal access tokens và không đưa token mới vào ứng dụng/IPA. License nên được xác thực qua backend HTTPS có secrets ở server.

Bản ZIP này chỉ cập nhật branding/workflow; chưa phải bản build/test Xcode. Các chức năng patch game có trong source gốc chưa được triển khai/kiểm thử lại.
