class PostsController < ApplicationController
  before_action :set_post, only: %i[show edit update destroy]

  def index
    @posts = Current.account.posts.visible.recent
  end

  def show
    fresh_when etag: [@post, Current.user]
  end

  def new
    @post = Current.account.posts.build
  end

  def create
    @post = Current.account.posts.build(post_params.merge(author: Current.user))
    if @post.save
      redirect_to @post, notice: "Post created."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    head :forbidden and return unless @post.editable_by?(Current.user)
  end

  def update
    head :forbidden and return unless @post.editable_by?(Current.user)
    if @post.update(post_params)
      redirect_to @post, notice: "Post updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    head :forbidden and return unless @post.editable_by?(Current.user)
    @post.destroy
    redirect_to posts_path, notice: "Post deleted."
  end

  private
    def set_post
      @post = Current.account.posts.find(params[:id])
    end

    def post_params
      params.expect(post: [:title, :body])
    end
end
