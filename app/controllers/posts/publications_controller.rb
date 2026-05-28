class Posts::PublicationsController < ApplicationController
  include PostScoped

  def create
    @post.publish(by: Current.user)
    redirect_to @post, notice: "Post published."
  end

  def destroy
    @post.unpublish
    redirect_to @post, notice: "Post unpublished."
  end
end
