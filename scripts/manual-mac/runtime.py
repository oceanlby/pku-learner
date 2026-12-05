from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import fitz, imageio_ffmpeg, numpy
from PIL import Image, ImageDraw, ImageFont
from rapidocr_onnxruntime import RapidOCR
with TemporaryDirectory() as tmp:
    wav=Path(tmp)/'tone.wav'
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-nostdin','-hide_banner','-loglevel','error','-f','lavfi','-i','sine=duration=0.25',str(wav)],check=True)
    assert wav.stat().st_size>256
    doc=fitz.open()
    doc.new_page().insert_text((30,60),'PKU COURSE NOTES')
    assert 'PKU COURSE NOTES' in doc[0].get_text()
    img=Image.new('RGB',(1100,240),'white')
    ImageDraw.Draw(img).text((30,65),'PKU COURSE NOTES',font=ImageFont.load_default(size=78),fill='black')
    rows,_=RapidOCR()(numpy.asarray(img))
    text=' '.join(row[1] for row in rows or []).upper()
    assert 'COURSE' in text and 'NOTES' in text,text
    print('Bundled Python ran OCR inference, generated a PDF and synthesized audio using the packaged FFmpeg.')
