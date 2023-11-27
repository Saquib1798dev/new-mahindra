nodbprepare = begin; Rails.application.config.nodbprepare; rescue; false; end

if nodbprepare.present?
  Rake.application.remove_task 'db:test:prepare'
  namespace :db do
    namespace :test do 
      task :prepare do |t|
        puts "skipping db prepare"
        # rewrite the task to not do anything you don't want
      end
    end
  end
end
