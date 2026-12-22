package funkin.data;

/**
 * An enum representing how camera zooming should work in `PlayState.hx`
 */
enum CameraType
{
	/**
	 * Uses `FlxG.camera.zoom = defaultCamZoom + defaultCamZoomAdd;` and `FlxTween.tween(this, {defaultCamZoom: zoom}, timeIGotLazy, {ease: easeIGotLazy});`
	 */
	DEFAULT;
	
	/**
	 * Uses `FlxG.camera.zoom = FlxMath.lerp(FlxG.camera.zoom, defaultCamZoom + defaultCamZoomAdd, speedVarIGotLazy);`
	 */
	LEGACY;
}