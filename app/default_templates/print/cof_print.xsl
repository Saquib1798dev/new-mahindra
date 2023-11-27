<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="deps-incidents">
  <xsl:apply-templates mode="copy_type" select=".">
    <xsl:with-param name="copy_type" select="'Certificate Of Fact'"/>
  </xsl:apply-templates>
  <xsl:apply-templates mode="details" select="."/>
</xsl:template>

<xsl:template match="*" mode="copy_type">
<xsl:param name="copy_type"/>
<table class="visible_table">
  <tr>
    <td style="text-align: center; width: 70px;"><strong><xsl:value-of select="$copy_type"/></strong></td>
  </tr>
</table>
</xsl:template>

<xsl:template match="*" mode="details">
<table class="visible_table">
  <tr>
  <td><b> LR#:</b></td>
    <td colspan="2">
      <xsl:value-of select="deps-incident/lr/number"/>-(
      <xsl:value-of select="deps-incident/lr/state"/> )
    </td>
  </tr>

  <tr>
  <td><b>Delivered At:</b> </td>
  <td colspan="2">
     <xsl:value-of select="deps-incident/delivered_at"/>
  </td>
  </tr>

  <tr>
  <td><b>Total No of Packages:</b> </td>
  <td colspan="2">
     <xsl:value-of select="deps-incident/total_units"/>
  </td>
  </tr>

  <tr>
  <td><b>DEPS Incident Type:</b> </td>
  <td colspan="2">
     <xsl:value-of select="incident-type"/>
  </td>
  </tr>

  <tr>
  <td><b>DEPS Status:</b> </td>
  <td colspan="2">
     <xsl:value-of select="status"/>
  </td>
  </tr>

  <tr>
  <td><b>Package Labels:</b> </td>
  <td colspan="2">
     <xsl:value-of select="deps-incident/package_labels"/>
  </td>
  </tr>


</table>
</xsl:template>


</xsl:stylesheet>
