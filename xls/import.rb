require 'rubygems'
require 'bundler/setup'

Bundler.require(:default)
Dotenv.load

# osuny = OsunyApi.new host: ENV['OSUNY_API_HOST'], token: ENV['OSUNY_API_TOKEN']
# website = osuny.communication.website ENV['OSUNY_WEBSITE_ID']

xlsx = Roo::Spreadsheet.open('./data/posts.xlsx', extension: :xlsx)

begin xlsx.info
  # ensure we can access basic infos on the excel file. If not the file was incorrect
rescue
  add_error("Unable to analyse the xlsx file", 0)
  xlsx = nil
end
