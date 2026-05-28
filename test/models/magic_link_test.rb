require "test_helper"

class MagicLinkTest < ActiveSupport::TestCase
  test "generates a 6-digit code on create" do
    link = identities(:alice).magic_links.create!
    assert_match(/\A\d{6}\z/, link.code)
    assert link.expires_at > Time.current
  end

  test "consume destroys the link and returns it" do
    link = identities(:alice).magic_links.create!
    consumed = MagicLink.consume(link.code)
    assert_equal link.code, consumed.code
    assert_not MagicLink.exists?(link.id)
  end

  test "consume returns nil for expired code" do
    link = identities(:alice).magic_links.create!
    link.update_column(:expires_at, 1.hour.ago)
    assert_nil MagicLink.consume(link.code)
  end

  test "cleanup deletes stale links" do
    identities(:alice).magic_links.create!.update_column(:expires_at, 1.hour.ago)
    assert_difference "MagicLink.count", -1 do
      MagicLink.cleanup
    end
  end
end
