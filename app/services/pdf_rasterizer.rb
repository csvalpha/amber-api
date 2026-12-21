require 'open3'

# Renders the pages of a PDF to JPGs with ghostscript. ImageMagick is not used,
# since its default security policy often blocks PDF input.
#
# Each page is fitted on A4 at 150 dpi, which bounds the rendered size (~1240x1754 px)
# whatever page size the PDF declares. At most MAX_PAGES pages are rendered and ghostscript
# is killed when it exceeds the deadline.
class PdfRasterizer
  TIMEOUT = 20 # seconds
  MAX_PAGES = 10

  class Error < StandardError; end

  # Yields the paths of the rendered pages in order; they are removed after the block
  def self.pages(pdf_path)
    Dir.mktmpdir('receipt') do |dir|
      command = ['gs', '-dSAFER', '-dBATCH', '-dNOPAUSE', '-dQUIET', '-sDEVICE=jpeg', '-dFirstPage=1',
                 "-dLastPage=#{MAX_PAGES}", '-r150', '-sPAPERSIZE=a4', '-dFIXEDMEDIA', '-dPDFFitPage',
                 "-sOutputFile=#{File.join(dir, 'page-%03d.jpg')}", pdf_path]
      raise Error, 'Could not rasterize PDF receipt' unless run_with_deadline(command)

      # e.g. an encrypted PDF: ghostscript succeeds without writing a page
      paths = Dir.glob(File.join(dir, 'page-*.jpg'))
      raise Error, 'PDF receipt has no readable pages' if paths.empty?

      yield paths
    end
  end

  def self.run_with_deadline(command)
    Open3.popen3(*command) do |stdin, _stdout, _stderr, wait_thread|
      stdin.close
      return wait_thread.value.success? if wait_thread.join(self::TIMEOUT)

      Process.kill('KILL', wait_thread.pid)
      wait_thread.join
      false
    end
  end
  private_class_method :run_with_deadline
end
