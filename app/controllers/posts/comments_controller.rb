class Posts::CommentsController < ApplicationController
  include PostScoped

  def create
    @comment = @post.comments.build(comment_params.merge(author: Current.user))
    if @comment.save
      respond_to do |format|
        format.html { redirect_to @post }
        format.turbo_stream
      end
    else
      redirect_to @post, alert: @comment.errors.full_messages.to_sentence
    end
  end

  def destroy
    @comment = @post.comments.find(params[:id])
    head :forbidden and return unless @comment.editable_by?(Current.user)
    @comment.destroy
    redirect_to @post
  end

  private
    def comment_params
      params.expect(comment: [:body])
    end
end
