require "test_helper"

class PostTest < ActiveSupport::TestCase
  test "publishing a draft creates a publication" do
    post = posts(:draft_post)
    user = users(:alice_at_acme)

    assert_difference "Post::Publication.count", 1 do
      post.publish(by: user)
    end

    assert post.reload.published?
    assert_equal user, post.publication.publisher
  end

  test "unpublishing a published post destroys the publication" do
    post = posts(:published_post)
    assert post.published?

    assert_difference "Post::Publication.count", -1 do
      post.unpublish
    end

    assert_not post.reload.published?
  end

  test "archiving creates an archival and makes post invisible" do
    post = posts(:published_post)
    user = users(:alice_at_acme)

    assert_difference "Post::Archival.count", 1 do
      post.archive(by: user)
    end

    assert post.reload.archived?
    assert_not_includes Post.visible, post
  end

  test "featuring records a curator and reason" do
    post = posts(:published_post)
    user = users(:alice_at_acme)

    post.feature(by: user, reason: "Editor's pick")

    assert post.reload.featured?
    assert_equal "Editor's pick", post.featuring.reason
    assert_equal user, post.featuring.curator
  end

  test "editable_by? returns true for the author only" do
    post = posts(:draft_post)
    assert post.editable_by?(users(:alice_at_acme))
    assert_not post.editable_by?(users(:bob_at_acme))
  end
end
