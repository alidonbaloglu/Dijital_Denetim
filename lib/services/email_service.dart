import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Email service for sending notifications
class EmailService {
  static const String _keySmtpEmail = 'smtp_email';
  static const String _keySmtpPassword = 'smtp_password';
  static const String _keyEmailEnabled = 'email_enabled';

  // Default sender email
  static const String defaultSenderEmail = 'donbalogluali28@gmail.com';

  /// Get SMTP settings from SharedPreferences
  Future<Map<String, dynamic>> getSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'email': prefs.getString(_keySmtpEmail) ?? defaultSenderEmail,
      'password': prefs.getString(_keySmtpPassword) ?? '',
      'enabled': prefs.getBool(_keyEmailEnabled) ?? false,
    };
  }

  /// Save SMTP settings
  Future<void> saveSettings({
    required String email,
    required String password,
    required bool enabled,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySmtpEmail, email);
    await prefs.setString(_keySmtpPassword, password);
    await prefs.setBool(_keyEmailEnabled, enabled);
  }

  /// Check if email is configured and enabled
  Future<bool> isEnabled() async {
    final settings = await getSettings();
    return settings['enabled'] == true &&
        settings['password'].toString().isNotEmpty;
  }

  /// Send audit assignment notification email
  Future<bool> sendAuditAssignmentEmail({
    required String recipientEmail,
    required String recipientName,
    required String checklistName,
    required String isMerkezi,
  }) async {
    try {
      final settings = await getSettings();

      if (!settings['enabled'] || settings['password'].toString().isEmpty) {
        print('Email not configured or disabled');
        return false;
      }

      final senderEmail = settings['email'] as String;
      final senderPassword = settings['password'] as String;

      // Gmail SMTP server
      final smtpServer = gmail(senderEmail, senderPassword);

      // Create message
      final message = Message()
        ..from = Address(senderEmail, 'Dijital Denetim Sistemi')
        ..recipients.add(recipientEmail)
        ..subject = 'Yeni Denetim Atandı - $isMerkezi'
        ..html =
            '''
          <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
            <div style="background-color: #1565C0; color: white; padding: 20px; text-align: center;">
              <h1 style="margin: 0;">Dijital Denetim Sistemi</h1>
            </div>
            <div style="padding: 20px; background-color: #f5f5f5;">
              <h2 style="color: #333;">Merhaba $recipientName,</h2>
              <p style="color: #666; font-size: 16px;">Size yeni bir denetim atandı.</p>
              
              <div style="background-color: white; padding: 15px; border-radius: 8px; margin: 20px 0;">
                <table style="width: 100%;">
                  <tr>
                    <td style="color: #888; padding: 5px 0;">Checklist:</td>
                    <td style="color: #333; font-weight: bold;">$checklistName</td>
                  </tr>
                  <tr>
                    <td style="color: #888; padding: 5px 0;">İş Merkezi:</td>
                    <td style="color: #333; font-weight: bold;">$isMerkezi</td>
                  </tr>
                </table>
              </div>
              
              <p style="color: #666;">Lütfen uygulamaya giriş yaparak denetimi tamamlayın.</p>
              
              <div style="margin-top: 30px; padding-top: 20px; border-top: 1px solid #ddd;">
                <p style="color: #999; font-size: 12px;">Bu e-posta otomatik olarak gönderilmiştir.</p>
              </div>
            </div>
          </div>
        ''';

      // Send email
      final sendReport = await send(message, smtpServer);
      print('Email sent: ${sendReport.toString()}');
      return true;
    } catch (e) {
      print('Email sending error: $e');
      return false;
    }
  }

  /// Test email configuration
  Future<bool> testConnection() async {
    try {
      final settings = await getSettings();

      if (settings['password'].toString().isEmpty) {
        return false;
      }

      final senderEmail = settings['email'] as String;
      final senderPassword = settings['password'] as String;

      // Gmail SMTP server
      final smtpServer = gmail(senderEmail, senderPassword);

      // Try to create connection
      final connection = PersistentConnection(smtpServer);
      await connection.close();
      return true;
    } catch (e) {
      print('Email test error: $e');
      return false;
    }
  }
}
