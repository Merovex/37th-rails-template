class Posts::FeaturingsController < ApplicationController
  include PostScoped

  def create
    @post.feature(by: Current.user, reason: featuring_params[:reason])
    redirect_to @post, notice: "Post featured."
  end

  def destroy
    @post.unfeature
    redirect_to @post, notice: "Post unfeatured."
  end

  private
    def featuring_params
      params.expect(featuring: [:reason])
    end
end
