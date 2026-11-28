# frozen_string_literal: true

require "test_helper"

class ReplyToTest < ActionMailer::TestCase
  setup do
    @golfer = golfers(:confirmed_paid)
    @previous_from = ENV["MAILER_FROM_EMAIL"]
    @previous_reply_to = ENV["MAILER_REPLY_TO_EMAIL"]
    ENV["MAILER_FROM_EMAIL"] = nil
    ENV["MAILER_REPLY_TO_EMAIL"] = nil
  end

  teardown do
    ENV["MAILER_FROM_EMAIL"] = @previous_from
    ENV["MAILER_REPLY_TO_EMAIL"] = @previous_reply_to
  end

  test "ApplicationMailer defaults from and reply_to to shimizu-technology.com addresses" do
    mail = GolferMailer.confirmation_email(@golfer)

    assert_equal [ "noreply@shimizu-technology.com" ], mail.from
    assert_equal [ "support@shimizu-technology.com" ], mail.reply_to
  end

  test "ApplicationMailer respects MAILER_REPLY_TO_EMAIL override" do
    ENV["MAILER_REPLY_TO_EMAIL"] = "help@example.test"

    mail = GolferMailer.confirmation_email(@golfer)

    assert_equal [ "help@example.test" ], mail.reply_to
  end

  test "UserInviteEmailService sets default support reply_to" do
    previous_key = ENV["RESEND_API_KEY"]
    previous_resend_from = ENV["RESEND_FROM_EMAIL"]
    ENV["RESEND_API_KEY"] = "test_resend_key"
    ENV["RESEND_FROM_EMAIL"] = "noreply@shimizu-technology.com"
    captured_payload = nil

    original_send = Resend::Emails.method(:send)
    Resend::Emails.define_singleton_method(:send) do |payload|
      captured_payload = payload
      { "id" => "re_invite_123" }
    end

    result = UserInviteEmailService.send_invite(
      user: users(:user_no_clerk),
      invited_by: users(:user_one),
      role: "admin"
    )

    assert_equal true, result
    assert_equal "support@shimizu-technology.com", captured_payload.fetch(:reply_to)
  ensure
    Resend::Emails.define_singleton_method(:send, original_send) if original_send
    ENV["RESEND_API_KEY"] = previous_key
    ENV["RESEND_FROM_EMAIL"] = previous_resend_from
  end
end
