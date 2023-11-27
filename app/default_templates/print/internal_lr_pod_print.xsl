<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>


<xsl:template match="lr">
  <xsl:if test="number != ''">
    <xsl:apply-templates mode="copy_type" select=".">
      <xsl:with-param name="copy_type" select="'Scanned PODs'"/>
    </xsl:apply-templates>
    <xsl:apply-templates mode="details" select="."/>
    <xsl:apply-templates mode="pod_details" select="."/>

  </xsl:if>
 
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
        <xsl:value-of select="number"/>- (
        <xsl:value-of select="status"/> )<br/>
      </td>
    </tr>
    <tr>
    <td><b>Summary:</b> </td>
    <td colspan="2">
       <xsl:value-of select="summary"/><br/>
    </td>
    </tr>
    <tr>
    <td><b>Total PODs:</b> </td>
    <td> <xsl:value-of select="totalpods"/><br/>
    </td>
    </tr>
  </table>
</xsl:template>

<xsl:template match="*" mode="pod_details">
<table class="visible_table">
<tr><td><b> LR#</b></td><td><b>Customer</b></td><td><b>LR Delivered Date</b></td><td><b> POD Branch </b></td><td><b>POD Received Date</b></td><td><b>POD Current Branch</b></td><td><b>Clean POD</b></td></tr>
<xsl:for-each select="pods/pod">
<tr style="height: 20px;">
    <td><xsl:value-of select='lr/number'/></td>
    <td><xsl:value-of select='customer'/></td>
    <td><xsl:value-of select='delivered_at'/></td>
    <td><xsl:value-of select='pod_branch'/></td>
    <td><xsl:value-of select='received_at_branch_date'/></td>
    <td><xsl:value-of select='pod_current_branch'/></td>
    <td><xsl:value-of select='clean_pod'/></td>
</tr>
</xsl:for-each>
</xsl:template>



</xsl:stylesheet>
