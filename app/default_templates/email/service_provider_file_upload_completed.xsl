<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="/eventable">
<p>
Hello,<br/><br/>

File <xsl:value-of select="document-file-name"/> Upload Process Completed.

--<br/>
Powered by www.shipx.in<br/>
</p>
</xsl:template>
</xsl:stylesheet>

