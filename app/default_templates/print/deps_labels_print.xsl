<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="deps-incidents">

  <xsl:for-each select="label">
    <br/><br/><br/><br/><br/>

    <div class="table" style="font-size: 1.25em;">
      <table class="invisible_table">
        <tr>
          <td style="width:160px"><b>&#160;&#160;&#160;DEPS Incident# :</b></td>
          <td style="width:130px"><xsl:value-of select='deps_number'/></td>
        </tr>
      </table>
      <table class="invisible_table">
        <tr>
          <td style="width:160px"><b>&#160;&#160;&#160;DEPS Type :</b></td>
          <td style="width:130px"><xsl:value-of select='incident_type'/></td>
        </tr>
      </table>
      <table class="invisible_table">
        <tr>
          <td style="width:160px"><b>&#160;&#160;&#160;LR# :</b></td>
          <td style="width:130px"><xsl:value-of select='lr_number'/></td>
        </tr>
      </table>
      <table class="invisible_table">
        <tr>
          <td style="width:160px"><b>&#160;&#160;&#160;Trip# :</b></td>
          <td style="width:130px"><xsl:value-of select='trip_number'/></td>
        </tr>
      </table>

      <table class="invisible_table">
        <tr>
          <td style="width:160px"><b>&#160;&#160;&#160;Package:</b></td>
          <td><span style="font-size: 28px;width:130px"><xsl:value-of select="position()" /></span> of <xsl:value-of select='count(../label)'/></td>
        </tr>
      </table>
      <table class="invisible_table">
        <tr>
          <td colspan="5" style="height:5%;">
            <center>
              <img style="width:300px; height:100px;"><xsl:attribute name="src"><xsl:value-of select='barcode'/></xsl:attribute></img><br/>
              <xsl:value-of select='number'/>
            </center>
          </td>
        </tr>
      </table>
    </div>
    <div class="clear"></div>
    <p style="page-break-after: always"/>
  </xsl:for-each>

<style>
body
{
 font-size: 15px;
    -moz-transform: scale(1.05);
    -ms-transform: scale(1.025);
    -o-transform: scale(1.025);
}
@media print 
{
   @page
   {
    size: auto;
  }
}
.table {
    width: 5.3in;
    height: 3in;
}

td {
    height: 5px;
   }   
</style>
</xsl:template>
</xsl:stylesheet>