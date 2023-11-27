namespace :query_analyzer do
  desc "Enables the query_analyzer plugin. Must restart server to take effect."
  task :on => :environment do
    unless File.exist?("#{Rails.root.to_s}/vendor/query_analyzer.tar.gz")
      Dir.chdir("#{Rails.root.to_s}/vendor") do
        url = "http://svn.nfectio.us/plugins/query_analyzer"
        puts "Loading query_analyzer from #{url}..."
        system "svn export #{url}"
        system "tar zcf query_analyzer.tar.gz query_analyzer"
        FileUtils.rm_rf("query_analyzer")
      end
    end
    Dir.chdir("#{Rails.root.to_s}/vendor/plugins") do
      system "tar zxf ../query_analyzer.tar.gz query_analyzer"
    end
    puts "QueryAnalyzer plugin enabled. Must restart server to take effect."
  end

  desc "Disables the query_analyzer plugin. Must restart server to take effect."
  task :off => :environment do
    FileUtils.rm_rf("#{Rails.root.to_s}/vendor/plugins/query_analyzer")
    puts "QueryAnalyzer plugin disabled. Must restart server to take effect."
  end
end
