[%# Add translateable documentation for label data source formatter functions here. %]
[%# Strictly maintain the same documentation format. Everything under span.comment can be modified as needed.%]
[%# root div id must be the documented data source formatter function name with prepended text 'dsfod-'%]

<div class="dsfod-doc" id="dsfod-barcode39">
    <span class="title">Barcode39</span>
    <span class="comment">
        Prints a barcode of format Code 39 from the source data including the barcode value as text.
        Barcode128 is recommended over this as it is a newer standard.
        Supported characters are uppercase letters (A through Z), numeric digits (0 through 9) and a number of special characters (-, ., $, /, +, %, and space).
        Lower case characters are automatically uppercased.<br/>
        Custom attributes:<br/>
        <b>x-scale=1.0</b><br/>
        <b>y-scale=1.0</b><br/>
        <b>showtext=1</b><br/>
        Example:<br/>
        <em>x-scale=1.0, y-scale=0.75, showtext=0</em>
        General custom attributes (usable with every data formatter):<br/>
        <b>year=1</b> keeps only the year of the resolved value, e.g. 'items.dateaccessioned' '2024-03-14' becomes '2024'. Empty values stay empty; a value with no extractable year aborts the printing with an error listing the failing Item.<br/>
    </span>
</div>
<div class="dsfod-doc" id="dsfod-barcode128">
    <span class="title">Barcode128</span>
    <span class="comment">
        Prints a barcode of format Code 128 from the source data including the barcode value as text.
        Supported characters are uppercase letters (A through Z), numeric digits (0 through 9) and a number of special characters (-, ., $, /, +, %, and space).
        Lower case characters are automatically uppercased.<br/>
        Custom attributes:<br/>
        <b>x-scale=1.0</b><br/>
        <b>y-scale=1.0</b><br/>
        <b>showtext=1</b><br/>
        Example:<br/>
        <em>x-scale=1.0, y-scale=0.75, showtext=0</em>
        General custom attributes (usable with every data formatter):<br/>
        <b>year=1</b> keeps only the year of the resolved value, e.g. 'items.dateaccessioned' '2024-03-14' becomes '2024'. Empty values stay empty; a value with no extractable year aborts the printing with an error listing the failing Item.<br/>
    </span>
</div>
<div class="dsfod-doc" id="dsfod-barcodeEAN13">
    <span class="title">BarcodeEAN13</span>
    <span class="comment">
        Prints a barcode of format EAN13 from the source data including the barcode value as text.
        The data source value must be exactly 13 characters long, with the checksum overwritten by the 13th character.
        EAN13 accepts only digits.<br/>
        Custom attributes:<br/>
        <b>x-scale=1.0</b><br/>
        <b>y-scale=1.0</b><br/>
        <b>showtext=1</b><br/>
        Example:<br/>
        <em>x-scale=1.0, y-scale=0.75, showtext=0</em>
        General custom attributes (usable with every data formatter):<br/>
        <b>year=1</b> keeps only the year of the resolved value, e.g. 'items.dateaccessioned' '2024-03-14' becomes '2024'. Empty values stay empty; a value with no extractable year aborts the printing with an error listing the failing Item.<br/>
    </span>
</div>
<div class="dsfod-doc" id="dsfod-barcodeEAN13checksum">
    <span class="title">BarcodeEAN13 with checksum</span>
    <span class="comment">
        Prints a barcode of format EAN13 from the source data including the barcode value as text.
        The data source value must be exactly 12 characters long, and the 13th character, aka. the checksum is calculated automatically.
        EAN13 accepts only digits.<br/>
        Custom attributes:<br/>
        <b>x-scale=1.0</b><br/>
        <b>y-scale=1.0</b><br/>
        <b>showtext=1</b><br/>
        Example:<br/>
        <em>x-scale=1.0, y-scale=0.75, showtext=0</em>
        General custom attributes (usable with every data formatter):<br/>
        <b>year=1</b> keeps only the year of the resolved value, e.g. 'items.dateaccessioned' '2024-03-14' becomes '2024'. Empty values stay empty; a value with no extractable year aborts the printing with an error listing the failing Item.<br/>
    </span>
</div>
<div class="dsfod-doc" id="dsfod-oneLiner">
    <span class="title">One-liner</span>
    <span class="comment">
        Prints the given data elements as one line, removing characters that wouldn't fit to the given width.<br/>
        Custom attributes:<br/>
        <b>center=1</b><br/>
        General custom attributes (usable with every data formatter):<br/>
        <b>year=1</b> keeps only the year of the resolved value, e.g. 'items.dateaccessioned' '2024-03-14' becomes '2024'. Empty values stay empty; a value with no extractable year aborts the printing with an error listing the failing Item.<br/>
    </span>
</div>
<div class="dsfod-doc" id="dsfod-oneLinerShrinkText">
    <span class="title">Shrinking one-liner</span>
    <span class="comment">
        Prints the given data elements as one line, shrinking the text by a maximum of 50% of the original size,
        removing characters that still wouldn't fit to the given width.
        General custom attributes (usable with every data formatter):<br/>
        <b>year=1</b> keeps only the year of the resolved value, e.g. 'items.dateaccessioned' '2024-03-14' becomes '2024'. Empty values stay empty; a value with no extractable year aborts the printing with an error listing the failing Item.<br/>
    </span>
</div>
<div class="dsfod-doc" id="dsfod-twoLiner">
    <span class="title">Two-liner</span>
    <span class="comment">
        Tries to print the given data elements as one line.<br/>
        If that fails, formatter splits the text to two lines,
        removing characters that still wouldn't fit to the given width.
        General custom attributes (usable with every data formatter):<br/>
        <b>year=1</b> keeps only the year of the resolved value, e.g. 'items.dateaccessioned' '2024-03-14' becomes '2024'. Empty values stay empty; a value with no extractable year aborts the printing with an error listing the failing Item.<br/>
    </span>
</div>
<div class="dsfod-doc" id="dsfod-twoLinerShrink">
    <span class="title">Shrinking two-liner</span>
    <span class="comment">
        Tries to print the given data elements as one line.<br/>
        If that fails, shrinks the font size by a maximum 30% and splits the text to two lines,
        removing characters that still wouldn't fit to the given width.
        General custom attributes (usable with every data formatter):<br/>
        <b>year=1</b> keeps only the year of the resolved value, e.g. 'items.dateaccessioned' '2024-03-14' becomes '2024'. Empty values stay empty; a value with no extractable year aborts the printing with an error listing the failing Item.<br/>
    </span>
</div>
<div class="dsfod-doc" id="dsfod-image">
    <span class="title">Image</span>
    <span class="comment">
        Print the given JPEG image.<br/>
        Data source needs to be the base64 encoded data of the Image.
        Remember to quote "" the data source to treat it as a text source.
        The PPI/DPI for the image is 72, which is a hard coded PostScript/PDF requirement.<br/>
        Custom attributes:<br/>
        <b>scale=1</b><i>The image fills the whole given element dimensions. Otherwise draws the image to the bottom right corner of the element area.</i><br/>
    </span>
</div>


<div id="dsfod-errors" style="display: none">
    <span class="dsfod-undefined-function-error error">This function doesn't exist!</span>
    <span class="dsfod-undocumented-function-error error">This function isn't documented!</span>
</div>