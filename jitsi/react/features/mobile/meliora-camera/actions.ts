import { Alert, NativeModules } from 'react-native';
import { mediaDevices } from 'react-native-webrtc';
import { v4 as uuidv4 } from 'uuid';

import { IStore } from '../../app/types';
import { MELIORA_CAMERA_FACING_MODE_CONFIRMED } from '../../base/media/actionTypes';
import { CAMERA_FACING_MODE, MEDIA_TYPE } from '../../base/media/constants';
import { TRACK_UPDATED } from '../../base/tracks/actionTypes';
import { getLocalTrack } from '../../base/tracks/functions.native';
import { muteLocal } from '../../video-menu/actions.native';

import { CameraSource, MELIORA_CAMERA_SET } from './reducer';

const nativeCamera: any = NativeModules.ExternalAPI;

function cameraTrack(store: IStore): any {
    return getLocalTrack(store.getState()['features/base/tracks'], MEDIA_TYPE.VIDEO)?.jitsiTrack?.getTrack?.();
}

function physicalFacing(store: IStore): CameraSource {
    const facing = cameraTrack(store)?.getSettings?.().facingMode;

    return facing === 'user' ? 'front' : facing === 'environment' ? 'rear' : 'unknown';
}

function fromNativeActive(active: string, store: IStore): CameraSource {
    return active === 'iphone' ? physicalFacing(store)
        : active === 'bfl' ? 'bfl'
            : active === 'unavailable' ? 'unavailable' : 'unknown';
}

function setCamera(value: Object) {
    return { type: MELIORA_CAMERA_SET, value };
}

export function cameraStatusFromNative(status: any) {
    return (dispatch: IStore['dispatch'], getState: IStore['getState']) => {
        const state = getState()['features/mobile/meliora-camera'];

        if (status.generation !== state.generation) {
            return;
        }
        dispatch(setCamera({
            active: fromNativeActive(status.active, { dispatch, getState }),
            desired: status.desired === 'bfl' ? 'bfl'
                : status.desired === 'iphone' ? physicalFacing({ dispatch, getState }) : state.desired,
            error: status.error,
            pending: Boolean(state.requestId) || Boolean(status.pending),
            preparing: Boolean(state.requestId) ? state.preparing : Boolean(status.preparing)
        }));
        if (status.active === 'unavailable' && !getState()['features/base/media'].video.muted) {
            // BFL stopped while video was enabled. Keep the session muted;
            // never expose the iPhone capturer as an implicit fallback.
            dispatch(muteLocal(true, MEDIA_TYPE.VIDEO));
        }
    };
}

/**
 * Re-read after a title-bar remount; an offered BFL device is not necessarily connected.
 *
 * @param {boolean} offerBFL - Whether this test conference offers the BFL option.
 * @returns {Function} A thunk that loads the current native and physical camera state.
 */
export function refreshCameraSource(offerBFL: boolean) {
    return async (dispatch: IStore['dispatch'], getState: IStore['getState']) => {
        if (getState()['features/mobile/meliora-camera'].requestId) {
            return;
        }
        try {
            const status: any = await nativeCamera.getMeliOraCameraState();
            const devices = await mediaDevices.enumerateDevices() as any[];
            const offered: CameraSource[] = [];

            if (devices.some(device => device.kind === 'videoinput' && device.facing === 'front')) {
                offered.push('front');
            }
            if (devices.some(device => device.kind === 'videoinput' && device.facing === 'environment')) {
                offered.push('rear');
            }
            if (offerBFL) {
                offered.push('bfl');
            }
            if (getState()['features/mobile/meliora-camera'].requestId) {
                return;
            }
            dispatch(setCamera({
                active: fromNativeActive(status.active, { dispatch, getState }),
                desired: status.desired === 'bfl' ? 'bfl'
                    : status.desired === 'iphone' ? physicalFacing({ dispatch, getState }) : 'unknown',
                error: status.error,
                generation: status.generation,
                offered,
                pending: Boolean(status.pending),
                preparing: Boolean(status.preparing)
            }));
        } catch (error) {
            dispatch(setCamera({ active: 'unknown', error: String(error) }));
        }
    };
}

async function applyPhysicalCamera(store: IStore, target: 'front' | 'rear', expectedTrack: any,
        allowMuted = false) {
    const track = cameraTrack(store);
    const expectedFacing = target === 'front' ? 'user' : 'environment';

    if (!track || track !== expectedTrack || (!allowMuted && !track.enabled)
        || track.readyState === 'ended') {
        throw new Error('The local camera track is unavailable or muted.');
    }
    const constraints = { ...track.getSettings(), facingMode: expectedFacing };

    delete constraints.deviceId;
    await track.applyConstraints(constraints);
    if (cameraTrack(store) !== track || track.readyState === 'ended'
        || (!allowMuted && !track.enabled)
        || track.getSettings().facingMode !== expectedFacing) {
        throw new Error('The camera track changed or the requested lens was not confirmed.');
    }
    store.dispatch({ type: MELIORA_CAMERA_FACING_MODE_CONFIRMED,
        cameraFacingMode: expectedFacing === 'user'
            ? CAMERA_FACING_MODE.USER : CAMERA_FACING_MODE.ENVIRONMENT });
    const jitsiTrack = getLocalTrack(store.getState()['features/base/tracks'], MEDIA_TYPE.VIDEO)?.jitsiTrack;

    store.dispatch({ type: TRACK_UPDATED, track: { jitsiTrack, mirror: target === 'front' } });
}

export function selectCameraSource(target: CameraSource) {
    return async (dispatch: IStore['dispatch'], getState: IStore['getState']) => {
        const store = { dispatch, getState };
        const before = getState()['features/mobile/meliora-camera'];

        const videoMuted = Boolean(getState()['features/base/media'].video.muted);
        const mutedExternalSelection = videoMuted && (before.active === 'bfl'
            || before.active === 'unavailable');

        if (before.pending || !before.generation || !before.offered.includes(target)
            || (target !== 'front' && target !== 'rear' && target !== 'bfl')
            || before.active === target || before.active === 'unknown'
            || (videoMuted && !mutedExternalSelection)) {
            return;
        }
        const requestId = uuidv4();
        const generation = before.generation;
        const expectedTrack = cameraTrack(store);
        const stillCurrent = () => {
            const current = getState()['features/mobile/meliora-camera'];

            return current.requestId === requestId && current.generation === generation;
        };

        dispatch(setCamera({ pending: true, preparing: target === 'bfl', requestId, error: undefined }));
        let bflDisabled = false;

        try {
            if (target === 'bfl') {
                const result = await nativeCamera.requestMeliOraBFLVideo(true, requestId, generation);

                if (!stillCurrent()) {
                    return;
                }
                if (result.active !== 'bfl') {
                    throw new Error('BFL activation was not confirmed.');
                }
            } else {
                if (before.active === 'bfl' || before.active === 'unavailable') {
                    const result = await nativeCamera.requestMeliOraBFLVideo(false, requestId, generation);

                    if (!stillCurrent()) {
                        return;
                    }
                    if (!result.pending) {
                        throw new Error('BFL deactivation did not enter physical selection.');
                    }
                    bflDisabled = true;
                }
                await applyPhysicalCamera(store, target, expectedTrack, mutedExternalSelection);
                if (!stillCurrent()) {
                    return;
                }
                if (bflDisabled) {
                    const result = await nativeCamera.completeMeliOraPhysicalCameraSelection(
                        true, target === 'front' ? 'user' : 'environment', generation);

                    if (!stillCurrent()) {
                        return;
                    }
                    if (result.active !== 'iphone') {
                        throw new Error('The iPhone capture was not confirmed.');
                    }
                }
            }
            if (stillCurrent()) {
                dispatch(setCamera({ active: target, desired: target, pending: false, preparing: false,
                    requestId: undefined, error: undefined }));
            }
        } catch (error) {
            if (!stillCurrent()) {
                return;
            }
            if (bflDisabled) {
                try {
                    const facing = physicalFacing(store);

                    await nativeCamera.completeMeliOraPhysicalCameraSelection(false,
                        facing === 'front' ? 'user' : facing === 'rear' ? 'environment' : '', generation);
                } catch (_) {
                    // Query the actual native state below; never claim rollback here.
                }
            }
            let active: CameraSource = 'unknown';
            let desired: CameraSource = before.desired;

            try {
                const status = await nativeCamera.getMeliOraCameraState();

                if (status.generation === generation) {
                    active = fromNativeActive(status.active, store);
                    desired = status.desired === 'bfl' ? 'bfl'
                        : status.desired === 'iphone' ? physicalFacing(store) : desired;
                }
            } catch (_) {
                // Leave or host replacement invalidated the request.
            }
            if (stillCurrent()) {
                Alert.alert('Camera source', String(error));
                dispatch(setCamera({ active, desired, pending: false, preparing: false,
                    requestId: undefined, error: String(error) }));
            }
        }
    };
}
