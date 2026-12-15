Labels.init();



$("#regionDeleter").click(function() {Labels.GUI.deleteActive()});
$("#copyItem").click(function() {Labels.GUI.copyActiveRegion()});
$("#cloneItem").click(function() {Labels.GUI.cloneActiveRegion()});
$("#closeEditor").click(function() {Labels.GUI.SheetEditor.hide()});
$("#elementDispenser").draggable({
    helper: "clone"
});
$("#saveSheet").click(function() {
    var sheet = Labels.Sheets.getActiveSheet();
    sheet.save();
});
$("#sc_scaleButton").click(function() {
    var scaleFactor = $("#sc_scaleFactor").val();
    Labels.Sheets.getActiveSheet().scale(scaleFactor);
});
$("#zoomIn").click(function() {
    Labels.GUI.setZoom(Labels.GUI.zoomFactor + 0.25);
});
$("#zoomOut").click(function() {
    Labels.GUI.setZoom(Labels.GUI.zoomFactor - 0.25);
});
$("#sc_imageUpload").change(function() {
    var input = this;
    var file = input.files[0];
    if (!file) return;

    var isJpeg = (file.type === "image/jpeg" || file.type === "image/jpg")
        || /\.jpe?g$/i.test(file.name);
    var isPng = (file.type === "image/png")
        || /\.png$/i.test(file.name);
    if (!isJpeg && !isPng) {
        alert("Only JPEG and PNG images are supported for the image formatter. PNG preserves transparency.");
        input.value = "";
        return;
    }

    var reader = new FileReader();
    reader.onload = function(event) {
        var dataUrl = event.target.result;
        var base64 = dataUrl.substring(dataUrl.indexOf(",") + 1);
        // Store as a quoted static text selector, matching the image data source format.
        $("#sc_dataFormat").val("image").change();
        $("#sc_dataSource").val('"' + base64 + '"').change();
        input.value = "";
    };
    reader.readAsDataURL(file);
});
$("#importNew").click(function() {
    var name = $("#importName").val();
    var username = $("#importUsername").val();
    var userid = $("#importUserId").val();
    var file = $('#importFile').prop('files')[0];
    Labels.GUI.SheetList.importSheet(name, username, userid, file);

});
$("#printLabels").click(function(event) {
    event.preventDefault();
    var postData = {};
    postData.op           = "printLabels";
    postData.sheetId      = Labels.GUI.activeSheetId;
    postData.barcodes     = $("#labelPrinter textarea#barcodes").val();
    postData.ignoreErrors = ($("#labelPrinter input#ignoreErrors").prop("checked") == "true") ? 1 : 0;
    postData.leftMargin   = $("#labelPrinter input#leftMargin").val();
    postData.topMargin    = $("#labelPrinter input#topMargin").val();
    postData.bottomMargin = $("#labelPrinter input#bottomMargin").val();
    postData.rightMargin  = $("#labelPrinter input#rightMargin").val();

    var getParams = jQuery.param( postData );
    window.location="/cgi-bin/koha/plugins/run.pl?class=Koha%3A%3APlugin%3A%3AFi%3A%3AKohaSuomi%3A%3ALabelPrinter&method=tool&"+getParams;
})
