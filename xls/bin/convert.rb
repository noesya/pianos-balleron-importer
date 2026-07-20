require 'json'
require 'bundler/setup'
require_relative 'convert/media'

Bundler.require(:default)

class Analyzer
  IDENTIFIER = 'pianos-projects'
  SITE_HOSTNAME = 'https://www.pianos.fr'

  attr_reader :data
  attr_reader :category_id

  def initialize(data, category_id)
    @data = data
    @category_id = category_id
  end

  def id
    data['Référence']
  end

  def migration_identifier
    "#{IDENTIFIER}-project-#{id}"
  end

  def hash
    {
      migration_identifier: migration_identifier,
      year: data['Année de fabrication'].to_i,
      category_ids: [
        category_id
      ],
      localizations: {
        fr: {
          migration_identifier: "#{migration_identifier}-fr",
          aliases: [
            "#{data['URL de la fiche'].gsub(SITE_HOSTNAME, '')}"
          ],
          title: data['Marque'] + ' ' + data['Année de fabrication'],
          summary: data['Description'],
          featured_image: {
            url: data["Image"]
          },
          published: true,
          blocks: blocks
        }
      }
    }
  end

  def blocks
    @title_index = 0
    @chapter_index = 0
    @image_index = -1 # Featured image is first
    @video_index = 0
    @embed_index = 0
    @datatable_index = 0
    @gallery_index = 0
    @blocks = []
    @chapter_content = ''
    add_datatable
    if data['Galerie']
      add_gallery(data['Galerie'])
    end
    if data['Vidéo']
      add_video(data['Vidéo'])
    end
    @blocks
  end

  protected

  def position
    @blocks.count
  end

  def flush_chapter
    add_chapter @chapter_content if @chapter_content != ''
  end

  def add_title(text)
    @blocks << {
      template_kind: 'title',
      migration_identifier: "#{migration_identifier}-title-#{@title_index}",
      position: position,
      title: text,
      data: {
        layout: 'classic'
      }
    }
    @title_index += 1
  end

  def add_chapter(text)
    clean_text = text.gsub(" class=\"spip_out\"", '')
                    .gsub(" class=\"spip\"", '')
    @blocks << {
      template_kind: 'chapter',
      migration_identifier: "#{migration_identifier}-chapter-#{@chapter_index}",
      position: position,
      data: {
        text: clean_text
      }
    }
    @chapter_content = ''
    @chapter_index += 1
  end

  def add_image(url)
    return if url.nil?
    @blocks << {
      template_kind: 'image',
      migration_identifier: "#{migration_identifier}-image-#{@image_index}",
      position: position,
      data: {
        url: url
      }
    }
    @image_index += 1
  end

  def add_video(url)
    return if url.nil?
    url = url.gsub('//www.youtube.com', 'https://www.youtube.com')
    @blocks << {
      template_kind: 'video',
      migration_identifier: "#{migration_identifier}-video-#{@video_index}",
      position: position,
      data: {
        url: url
      }
    }
    @video_index += 1
  end

  def add_embed(code)
    @blocks << {
      template_kind: 'video',
      migration_identifier: "#{migration_identifier}-embed-#{@embed_index}",
      position: position,
      data: {
        code: code
      }
    }
    @embed_index += 1
  end

  def add_gallery(urls)
    @blocks << {
      template_kind: 'gallery',
      migration_identifier: "#{migration_identifier}-gallery-#{@gallery_index}",
      position: position,
      data: {
        elements: urls.split(', ').map { |url| { image: { url: url } } }
      }
    }
    @gallery_index += 1
  end

  def add_datatable
    columns = ['Modèle', 'Taille', 'Facture', 'Mécanique', 'Clavier', 'Ébénisterie', 'Finition', 'Style' ,'Année de restauration','Ville de livraison', 'État', 'Prix']
    datatable_entries = data.slice(*columns)
    @blocks << {
      template_kind: 'datatable',
      migration_identifier: "#{migration_identifier}-embed-#{@datatable_index}",
      position: position,
      data: {
        columns: datatable_entries.first,
        elements: datatable_entries.drop(1).map { |key, value| { cells: [key, value] } }
      }
    }
    @datatable_index += 1
  end
end

SOURCE_DIRECTORY = './data/'

def convert_id(id)
  puts "Convert id #{id}"
  convert_path "#{SOURCE_DIRECTORY}#{id}.csv"
end

def convert_path(path, category_id)
  puts "Convert path #{path}"
  sheet = Roo::Spreadsheet.open(path)

  sheet.parse(headers: true).each_with_index do |row, index|
    next if index == 0 # head row
    analyzer = Analyzer.new(row, category_id)
    File.write("converted/#{analyzer.id}.json", analyzer.hash.to_json)
  end
end

def convert_restaured
  convert_path("data/pianos_restaures.xlsx", "da0ea0b8-a5b8-4095-99f6-856f1c1de636")
end

def convert_to_sell
  convert_path("data/pianos_a_vendre.xlsx", "24ad5c1b-c19f-459d-b15b-37d9a889e854")
end

if !ARGV.empty?
  puts ARGV.first
  if ARGV.first == "restaured"
    convert_restaured
  elsif ARGV.first == "to_sell"
    convert_to_sell
  end
end