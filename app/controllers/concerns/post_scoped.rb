module PostScoped
  extend ActiveSupport::Concern

  included do
    before_action :set_post
  end

  private
    def set_post
      @post = Current.account.posts.find(params[:post_id])
    end
end
