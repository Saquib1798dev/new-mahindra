<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="eventable">
<p>
Hello,<br/><br/>
 
Please find attached LR's for Submanifest Number <xsl:value-of select="trip-number" />-<xsl:value-of select="number">[<xsl:value-of select="lr-numbers"/>].
<br/><br/>

--<br/>
Powered by www.shipx.in<br/>
</p>
</xsl:template>
</xsl:stylesheet>

