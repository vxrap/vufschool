require "test_helper"

class PhotoProcessorTest < ActiveSupport::TestCase
  def upload(bytes, name, type)
    file = Tempfile.new([ "upload", File.extname(name) ])
    file.binmode
    file.write(bytes)
    file.rewind
    Rack::Test::UploadedFile.new(file.path, type, true, original_filename: name)
  end

  def png_with_alpha
    Vips::Image.black(300, 200).bandjoin([ 128 ]).write_to_buffer(".png")
  end

  test "пересохраняет картинку в JPEG без прозрачности и метаданных" do
    result = PhotoProcessor.call(upload(png_with_alpha, "me.png", "image/png"))
    image = Vips::Image.new_from_file(result.path)
    assert_equal "image/jpeg", Marcel::MimeType.for(Pathname.new(result.path))
    assert_equal 300, image.width
    assert_not image.has_alpha?
    assert_not_includes image.get_fields, "exif-data"
  end

  test "уменьшает большие фото" do
    big = Vips::Image.black(3000, 1500).write_to_buffer(".jpg")
    image = Vips::Image.new_from_file(PhotoProcessor.call(upload(big, "big.jpg", "image/jpeg")).path)
    assert_equal 2000, image.width
  end

  test "отклоняет не-картинки, SVG и пустые файлы, даже с расширением .jpg" do
    assert_raises(PhotoProcessor::Error) { PhotoProcessor.call(upload("#!/bin/sh\necho hi", "evil.jpg", "image/jpeg")) }
    svg = %(<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>)
    assert_raises(PhotoProcessor::Error) { PhotoProcessor.call(upload(svg, "x.svg", "image/svg+xml")) }
    assert_raises(PhotoProcessor::Error) { PhotoProcessor.call(upload("", "empty.jpg", "image/jpeg")) }
  end
end
