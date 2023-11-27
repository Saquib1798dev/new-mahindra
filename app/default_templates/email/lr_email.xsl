<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="lr">
<p>
Hello,<br/><br/>

Please find attached LR.<br/>
LR Number <xsl:value-of select="number" /><br/><br/>

--<br/>
Powered by www.shipx.in<br/>
</p>
</xsl:template>
</xsl:stylesheet>

