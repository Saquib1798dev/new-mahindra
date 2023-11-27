<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="/invoice">
<p>
Hello,<br/><br/>

Please find attached invoice.<br/>
<b>Invoice Number: </b> <xsl:value-of select="number" /><br/>
<xsl:if test="send-pod-url = 'true'">
Please download the POD copies from the following link <br/>
    <b>POD Zip: </b>
    <xsl:variable name="hyperlink"><xsl:value-of select="pod-url" /></xsl:variable>
    <a href="{$hyperlink}"> <xsl:value-of select="pod-url" /></a>
 </xsl:if><br/><br/>

--<br/>
Powered by www.shipx.in<br/>
</p>
</xsl:template>
</xsl:stylesheet>

