class NotifyWatchersJob < ApplicationJob
  queue_as :default

  def perform(post)
    post.notify_watchers_now
  end
end
