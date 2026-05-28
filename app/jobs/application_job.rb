class ApplicationJob < ActiveJob::Base
  retry_on ActiveRecord::Deadlocked
end

ActiveSupport.on_load(:active_job) do
  prepend AccountScoped
end
