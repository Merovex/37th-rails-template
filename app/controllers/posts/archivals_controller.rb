class Posts::ArchivalsController < ApplicationController
  include PostScoped

  def create
    @post.archive(by: Current.user)
    redirect_to posts_path, notice: "Post archived."
  end

  def destroy
    @post.unarchive
    redirect_to @post, notice: "Post restored."
  end
end
